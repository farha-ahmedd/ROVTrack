import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../trips/providers/trips_provider.dart';
import '../providers/transactions_provider.dart';
import '../models/transaction.dart' as models;

class TransactionFormScreen extends ConsumerStatefulWidget {
  final models.Transaction? transaction;

  const TransactionFormScreen({super.key, this.transaction});

  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _type;
  late TextEditingController _amountController;
  late String _category;
  late TextEditingController _descriptionController;
  late String _date;
  int? _linkedTripId;
  bool _saving = false;

  bool get _isEditing => widget.transaction != null;

  static const _types = [
    ('expense', 'Expense'),
    ('withdrawal', 'Withdrawal'),
    ('income_credit', 'Income Credit'),
    ('adjustment', 'Adjustment'),
  ];

  @override
  void initState() {
    super.initState();
    final t = widget.transaction;
    _type = t?.type ?? 'expense';
    _amountController =
        TextEditingController(text: t?.amount.toString() ?? '');
    _category = t?.category ?? 'Travel';
    _descriptionController =
        TextEditingController(text: t?.description ?? '');
    _date = t?.date ?? DateTime.now().toIso8601String().substring(0, 10);
    _linkedTripId = t?.linkedTripId;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_date) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.primary,
              surface: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _date =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final body = {
        'type': _type,
        'amount': double.parse(_amountController.text),
        'category': _category,
        'description': _descriptionController.text.isEmpty
            ? null
            : _descriptionController.text,
        'date': _date,
        'linked_trip_id': _linkedTripId,
      };

      if (_isEditing) {
        await ref
            .read(transactionsProvider.notifier)
            .updateTransaction(widget.transaction!.id, body);
      } else {
        await ref.read(transactionsProvider.notifier).createTransaction(body);
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final tripsAsync = ref.watch(tripsProvider);
    final categories = categoriesAsync.whenOrNull(data: (c) => c) ?? ['Travel'];
    final trips = tripsAsync.whenOrNull(data: (t) => t) ?? [];

    if (!categories.contains(_category) && categories.isNotEmpty) {
      _category = categories.first;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Transaction' : 'Add Transaction'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Type'),
                items: _types.map((t) {
                  return DropdownMenuItem(value: t.$1, child: Text(t.$2));
                }).toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(labelText: 'Amount'),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Required';
                  if (double.tryParse(v) == null) return 'Invalid number';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: categories.contains(_category) ? _category : categories.first,
                decoration: const InputDecoration(labelText: 'Category'),
                items: categories.map((c) {
                  return DropdownMenuItem(value: c, child: Text(c));
                }).toList(),
                onChanged: (v) => setState(() => _category = v!),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    suffixIcon: Icon(Icons.calendar_today, size: 18),
                  ),
                  child: Text(
                    _date,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int?>(
                value: _linkedTripId,
                decoration: const InputDecoration(labelText: 'Linked trip (optional)'),
                items: [
                  const DropdownMenuItem<int?>(value: null, child: Text('None')),
                  ...trips.map((t) {
                    return DropdownMenuItem<int?>(
                        value: t.id, child: Text(t.title));
                  }),
                ],
                onChanged: (v) => setState(() => _linkedTripId = v),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 2,
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEditing ? 'Update' : 'Save'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
