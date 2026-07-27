import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/allowance.dart';
import '../../models/trip.dart';
import '../../providers/finance_provider.dart';
import '../../providers/trip_provider.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/feedback.dart';
import '../auth/auth_scaffold.dart';

/// Add or edit a trip. Pass an existing [trip] to edit; omit it to create.
class TripFormScreen extends StatefulWidget {
  const TripFormScreen({super.key, this.trip});

  final Trip? trip;

  bool get isEditing => trip != null;

  @override
  State<TripFormScreen> createState() => _TripFormScreenState();
}

/// A single editable allowance row (label + amount controllers).
class _AllowanceRow {
  _AllowanceRow({String label = '', String amount = ''})
      : label = TextEditingController(text: label),
        amount = TextEditingController(text: amount);
  final TextEditingController label;
  final TextEditingController amount;

  void dispose() {
    label.dispose();
    amount.dispose();
  }
}

class _TripFormScreenState extends State<TripFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _vessel;
  late final TextEditingController _role;
  late final TextEditingController _client;
  late final TextEditingController _system;
  late final TextEditingController _dayRate;
  late final TextEditingController _notes;
  final List<_AllowanceRow> _allowanceRows = <_AllowanceRow>[];

  late DateTime _startDate;
  DateTime? _endDate;
  late String _currency;
  bool _saving = false;
  late String _initialSignature;

  @override
  void initState() {
    super.initState();
    final Trip? t = widget.trip;
    _vessel = TextEditingController(text: t?.vessel ?? '');
    _role = TextEditingController(text: t?.role ?? '');
    _client = TextEditingController(text: t?.client ?? '');
    _system = TextEditingController(text: t?.system ?? '');
    _dayRate =
        TextEditingController(text: t == null ? '' : _trimZeros(t.dayRate));
    _notes = TextEditingController(text: t?.notes ?? '');
    for (final Allowance a in t?.allowances ?? const <Allowance>[]) {
      _allowanceRows
          .add(_AllowanceRow(label: a.label, amount: _trimZeros(a.amount)));
    }
    _startDate = t?.startDate ?? DateUtils.dateOnly(DateTime.now());
    _endDate = t?.endDate;
    _currency = t?.currency ?? kSupportedCurrencies.first;
    _initialSignature = _signature();
  }

  @override
  void dispose() {
    _vessel.dispose();
    _role.dispose();
    _client.dispose();
    _system.dispose();
    _dayRate.dispose();
    _notes.dispose();
    for (final _AllowanceRow r in _allowanceRows) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = null;
      });
    }
  }

  Future<void> _pickEndDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate,
      firstDate: _startDate,
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    // Warn only if this trip is ongoing *now* and another ongoing trip exists.
    final bool ongoingNow = _endDate == null &&
        !DateUtils.dateOnly(_startDate)
            .isAfter(DateUtils.dateOnly(DateTime.now()));
    if (ongoingNow) {
      final bool anotherOngoing = context
          .read<TripProvider>()
          .trips
          .any((Trip t) => t.isOngoing && t.id != widget.trip?.id);
      if (anotherOngoing) {
        final bool proceed = await confirmDialog(
          context,
          title: 'Another ongoing trip',
          message: 'You already have an ongoing trip. Do you want to add '
              'this one as well?',
          confirmLabel: 'Continue',
          destructive: false,
        );
        if (!proceed || !mounted) return;
      }
    }

    setState(() => _saving = true);

    final double rate = double.parse(_dayRate.text.trim());
    final List<Allowance> allowances = _allowanceRows
        .map((_AllowanceRow r) => Allowance(
              label: r.label.text.trim().isEmpty
                  ? 'Allowance'
                  : r.label.text.trim(),
              amount: double.tryParse(r.amount.text.trim()) ?? 0,
            ))
        .where((Allowance a) => a.amount != 0)
        .toList();

    final Trip base = (widget.trip ??
            Trip(
              id: '',
              vessel: '',
              startDate: _startDate,
              dayRate: rate,
              currency: _currency,
            ))
        .copyWith(
      vessel: _vessel.text.trim(),
      role: _role.text.trim().isEmpty ? null : _role.text.trim(),
      client: _client.text.trim().isEmpty ? null : _client.text.trim(),
      system: _system.text.trim().isEmpty ? null : _system.text.trim(),
      startDate: _startDate,
      endDate: _endDate,
      clearEndDate: _endDate == null,
      dayRate: rate,
      currency: _currency,
      allowances: allowances,
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );

    try {
      final TripProvider provider = context.read<TripProvider>();
      final Trip saved = widget.isEditing
          ? await provider.updateTrip(base)
          : await provider.addTrip(base);
      // Auto-bank income for completed trips (and clear it for ongoing ones).
      if (mounted) {
        await context.read<FinanceProvider>().onTripSaved(saved);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context, widget.isEditing ? 'Trip updated' : 'Trip added');
    } on DataException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Snapshot of every field, used to detect real changes.
  String _signature() => <String>[
        _vessel.text.trim(),
        _client.text.trim(),
        _system.text.trim(),
        _role.text.trim(),
        _notes.text.trim(),
        _dayRate.text.trim(),
        _currency,
        _startDate.toIso8601String(),
        _endDate?.toIso8601String() ?? '',
        _allowanceRows
            .map((_AllowanceRow r) =>
                '${r.label.text.trim()}:${r.amount.text.trim()}')
            .join('|'),
      ].join('~');

  bool _isChanged() => _signature() != _initialSignature;

  /// Intercepts back navigation to offer Save or Discard — only if changed.
  Future<void> _onPop(bool didPop) async {
    if (didPop || _saving) return;
    if (!_isChanged()) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final String? choice = await saveOrDiscardDialog(
      context,
      title: 'Save trip?',
      message: 'Do you want to save this trip or discard it?',
    );
    if (!mounted) return;
    if (choice == 'discard') {
      Navigator.of(context).pop();
    } else if (choice == 'save') {
      await _save(); // pops on success; stays if validation fails
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) => _onPop(didPop),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.isEditing ? 'Edit trip' : 'Add trip'),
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
                  TextFormField(
                    controller: _vessel,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Vessel / installation',
                      prefixIcon: Icon(Icons.directions_boat_outlined),
                    ),
                    validator: (String? v) =>
                        Validators.required(v, 'a vessel or installation'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _client,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Client',
                      prefixIcon: Icon(Icons.business_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _system,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'System',
                      prefixIcon: Icon(Icons.precision_manufacturing_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _role,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Role (optional)',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DateTile(
                    label: 'Start date',
                    value: Formatters.date(_startDate),
                    onTap: _pickStartDate,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _DateTile(
                    label: 'End date',
                    value: _endDate == null
                        ? 'Ongoing'
                        : Formatters.date(_endDate!),
                    onTap: _pickEndDate,
                    onClear: _endDate == null
                        ? null
                        : () => setState(() => _endDate = null),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _dayRate,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: <TextInputFormatter>[
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}')),
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Day rate',
                            prefixIcon: Icon(Icons.payments_outlined),
                          ),
                          validator: (String? v) {
                            final double? d = double.tryParse((v ?? '').trim());
                            if (d == null) return 'Enter a rate';
                            if (d < 0) return 'Must be positive';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _currency,
                          decoration:
                              const InputDecoration(labelText: 'Currency'),
                          items: kSupportedCurrencies
                              .map((String c) => DropdownMenuItem<String>(
                                    value: c,
                                    child: Text(c),
                                  ))
                              .toList(),
                          onChanged: (String? v) =>
                              setState(() => _currency = v ?? _currency),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _buildAllowances(context),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Notes (optional)',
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
                        : Text(widget.isEditing ? 'Save changes' : 'Add trip'),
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

  Widget _buildAllowances(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(Icons.card_giftcard_outlined,
                size: 20, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Text('Allowances',
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (int i = 0; i < _allowanceRows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _allowanceRows[i].label,
                    decoration: const InputDecoration(
                      labelText: 'Label',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _allowanceRows[i].amount,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  color: theme.colorScheme.error,
                  onPressed: () => setState(() {
                    _allowanceRows.removeAt(i).dispose();
                  }),
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          onPressed: () =>
              setState(() => _allowanceRows.add(_AllowanceRow())),
          icon: const Icon(Icons.add),
          label: const Text('Add allowance'),
        ),
      ],
    );
  }

  static String _trimZeros(double v) =>
      v.truncateToDouble() == v ? v.toStringAsFixed(0) : v.toString();
}

/// Tappable field that opens a date picker.
class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_outlined),
          suffixIcon: onClear != null
              ? IconButton(icon: const Icon(Icons.clear), onPressed: onClear)
              : const Icon(Icons.chevron_right),
        ),
        child: Text(value),
      ),
    );
  }
}
