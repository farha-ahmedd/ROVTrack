import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../providers/trips_provider.dart';
import '../models/trip.dart';

class TripFormScreen extends ConsumerStatefulWidget {
  final Trip? trip;

  const TripFormScreen({super.key, this.trip});

  @override
  ConsumerState<TripFormScreen> createState() => _TripFormScreenState();
}

class _TripFormScreenState extends ConsumerState<TripFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _dailyRateController;
  late TextEditingController _allowanceController;
  late TextEditingController _notesController;
  late String _startDate;
  late String _endDate;
  late bool _isOngoing;
  bool _saving = false;

  bool get _isEditing => widget.trip != null;

  @override
  void initState() {
    super.initState();
    final t = widget.trip;
    _titleController = TextEditingController(text: t?.title ?? '');
    _dailyRateController =
        TextEditingController(text: t?.dailyRate.toString() ?? '');
    _allowanceController =
        TextEditingController(text: t?.allowance.toString() ?? '0');
    _notesController = TextEditingController(text: t?.notes ?? '');
    _startDate = t?.startDate ?? '';
    _endDate = t?.endDate ?? '';
    _isOngoing = t?.isOngoing ?? false;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dailyRateController.dispose();
    _allowanceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final initial = isStart
        ? (_startDate.isNotEmpty ? DateTime.tryParse(_startDate) : now)
        : (_endDate.isNotEmpty ? DateTime.tryParse(_endDate) : now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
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
      final formatted =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        if (isStart) {
          _startDate = formatted;
        } else {
          _endDate = formatted;
        }
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Start date is required')),
      );
      return;
    }
    if (!_isOngoing && _endDate.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date is required for completed trips')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final body = {
        'title': _titleController.text.trim(),
        'start_date': _startDate,
        'end_date': _isOngoing ? null : _endDate,
        'is_ongoing': _isOngoing,
        'daily_rate': double.parse(_dailyRateController.text),
        'allowance': double.tryParse(_allowanceController.text) ?? 0,
        'notes': _notesController.text.isEmpty ? null : _notesController.text,
      };

      if (_isEditing) {
        await ref.read(tripsProvider.notifier).updateTrip(widget.trip!.id, body);
      } else {
        await ref.read(tripsProvider.notifier).createTrip(body);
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Trip' : 'New Trip'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _DateField(
                      label: 'Start date',
                      value: _startDate,
                      onTap: () => _pickDate(true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DateField(
                      label: 'End date',
                      value: _endDate,
                      onTap: _isOngoing ? null : () => _pickDate(false),
                      enabled: !_isOngoing,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                value: _isOngoing,
                onChanged: (v) => setState(() => _isOngoing = v),
                title: const Text(
                  'Ongoing (no end date)',
                  style: TextStyle(fontSize: 14),
                ),
                activeColor: AppColors.accent,
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _dailyRateController,
                      decoration: const InputDecoration(labelText: 'Daily rate'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        final n = double.tryParse(v);
                        if (n == null || n < 0) return 'Invalid';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _allowanceController,
                      decoration: const InputDecoration(labelText: 'Allowance'),
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(labelText: 'Notes'),
                maxLines: 3,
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
                      : Text(_isEditing ? 'Update Trip' : 'Create Trip'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool enabled;

  const _DateField({
    required this.label,
    required this.value,
    this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          enabled: enabled,
          suffixIcon: const Icon(Icons.calendar_today, size: 18),
        ),
        child: Text(
          value.isEmpty ? 'Select' : value,
          style: TextStyle(
            color: enabled
                ? (value.isEmpty ? AppColors.textMuted : AppColors.textPrimary)
                : AppColors.textMuted,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
