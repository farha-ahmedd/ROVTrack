import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/finance_transaction.dart';
import '../../providers/finance_provider.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/currency_rates.dart';
import '../../utils/formatters.dart';
import '../../widgets/feedback.dart';

/// Add or edit a manual transaction (expense / withdrawal / adjustment).
/// Salary credits are created from the dashboard, not here.
class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({super.key, this.transaction});

  final FinanceTransaction? transaction;

  bool get isEditing => transaction != null;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _amount;
  late final TextEditingController _description;
  late final TextEditingController _adjustmentCategory;

  late TransactionType _type;
  late String _category;
  late DateTime _date;
  bool _saving = false;
  late String _initialSignature;

  static const List<TransactionType> _selectableTypes = <TransactionType>[
    TransactionType.expense,
    TransactionType.withdrawal,
    TransactionType.adjustment,
  ];

  late final String _baseCurrency;

  @override
  void initState() {
    super.initState();
    _baseCurrency = context.read<FinanceProvider>().settings.baseCurrency;
    final FinanceTransaction? t = widget.transaction;
    // Stored amounts are USD; show them in the user's display currency.
    _amount = TextEditingController(
        text: t == null
            ? ''
            : _trimZeros(CurrencyRates.fromUsd(t.amount, _baseCurrency)));
    _description = TextEditingController(text: t?.description ?? '');
    _type = t?.type ?? TransactionType.expense;
    if (_type == TransactionType.incomeCredit) {
      _type = TransactionType.adjustment; // salary credits aren't editable here
    }
    _category = (t != null && kExpenseCategories.contains(t.category))
        ? t.category
        : kExpenseCategories.first;
    _adjustmentCategory =
        TextEditingController(text: t?.category ?? 'Adjustment');
    _date = t?.date ?? DateTime.now();
    _initialSignature = _signature();
  }

  String _signature() => <String>[
        _amount.text.trim(),
        _type.name,
        _category,
        _adjustmentCategory.text.trim(),
        _description.text.trim(),
        _date.toIso8601String(),
      ].join('~');

  bool _isChanged() => _signature() != _initialSignature;

  Future<void> _onPop(bool didPop) async {
    if (didPop || _saving) return;
    if (!_isChanged()) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final String? choice = await saveOrDiscardDialog(context,
        title: 'Save entry?',
        message: 'Do you want to save this entry or discard it?');
    if (!mounted) return;
    if (choice == 'discard') {
      Navigator.of(context).pop();
    } else if (choice == 'save') {
      await _save();
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _adjustmentCategory.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    // Input is in the display currency; store canonically in USD.
    final double amount =
        CurrencyRates.toUsd(double.parse(_amount.text.trim()), _baseCurrency);
    final String category = _type == TransactionType.adjustment
        ? (_adjustmentCategory.text.trim().isEmpty
            ? 'Adjustment'
            : _adjustmentCategory.text.trim())
        : _category;

    final FinanceTransaction base = (widget.transaction ??
            FinanceTransaction(
              id: '',
              amount: amount,
              type: _type,
              category: category,
              date: _date,
            ))
        .copyWith(
      amount: amount,
      type: _type,
      category: category,
      date: _date,
      description:
          _description.text.trim().isEmpty ? null : _description.text.trim(),
    );

    try {
      final FinanceProvider finance = context.read<FinanceProvider>();
      if (widget.isEditing) {
        await finance.updateTransaction(base);
      } else {
        await finance.addTransaction(base);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, widget.isEditing ? 'Entry updated' : 'Entry added');
    } on DataException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdjustment = _type == TransactionType.adjustment;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) => _onPop(didPop),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Edit entry' : 'Add entry'),
        ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: <Widget>[
                  SegmentedButton<TransactionType>(
                    segments: _selectableTypes
                        .map((TransactionType t) =>
                            ButtonSegment<TransactionType>(
                              value: t,
                              label: Text(t.label),
                            ))
                        .toList(),
                    selected: <TransactionType>{_type},
                    onSelectionChanged: (Set<TransactionType> s) =>
                        setState(() => _type = s.first),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^-?\d*\.?\d{0,2}')),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Amount ($_baseCurrency)',
                      helperText: isAdjustment
                          ? 'Use a minus sign for a negative correction'
                          : null,
                      prefixIcon: const Icon(Icons.tag_outlined),
                    ),
                    validator: (String? v) {
                      final double? d = double.tryParse((v ?? '').trim());
                      if (d == null) return 'Enter an amount';
                      if (!isAdjustment && d <= 0) return 'Must be positive';
                      if (d == 0) return 'Cannot be zero';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (isAdjustment)
                    TextFormField(
                      controller: _adjustmentCategory,
                      decoration: const InputDecoration(
                        labelText: 'Label',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                    )
                  else
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: kExpenseCategories
                          .map((String c) => DropdownMenuItem<String>(
                                value: c,
                                child: Text(c),
                              ))
                          .toList(),
                      onChanged: (String? v) =>
                          setState(() => _category = v ?? _category),
                    ),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        prefixIcon: Icon(Icons.calendar_today_outlined),
                        suffixIcon: Icon(Icons.chevron_right),
                      ),
                      child: Text(Formatters.date(_date)),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _description,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Description (optional)',
                      alignLabelWithHint: true,
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.isEditing ? 'Save changes' : 'Add entry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  static String _trimZeros(double v) =>
      v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toString();
}
