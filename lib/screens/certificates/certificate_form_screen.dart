import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/certificate.dart';
import '../../providers/certificate_provider.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/feedback.dart';
import '../auth/auth_scaffold.dart';

/// Add or edit a certificate. Pass an existing [certificate] to edit.
class CertificateFormScreen extends StatefulWidget {
  const CertificateFormScreen({super.key, this.certificate});

  final Certificate? certificate;

  bool get isEditing => certificate != null;

  @override
  State<CertificateFormScreen> createState() => _CertificateFormScreenState();
}

class _CertificateFormScreenState extends State<CertificateFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _issuer;
  late final TextEditingController _reference;
  late final TextEditingController _notes;

  DateTime? _issueDate;
  DateTime? _expiryDate;
  bool _saving = false;
  late String _initialSignature;

  @override
  void initState() {
    super.initState();
    final Certificate? c = widget.certificate;
    _name = TextEditingController(text: c?.name ?? '');
    _issuer = TextEditingController(text: c?.issuer ?? '');
    _reference = TextEditingController(text: c?.reference ?? '');
    _notes = TextEditingController(text: c?.notes ?? '');
    _issueDate = c?.issueDate;
    _expiryDate = c?.expiryDate;
    _initialSignature = _signature();
  }

  String _signature() => <String>[
        _name.text.trim(),
        _issuer.text.trim(),
        _reference.text.trim(),
        _notes.text.trim(),
        _issueDate?.toIso8601String() ?? '',
        _expiryDate?.toIso8601String() ?? '',
      ].join('~');

  bool _isChanged() => _signature() != _initialSignature;

  Future<void> _onPop(bool didPop) async {
    if (didPop || _saving) return;
    if (!_isChanged()) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final String? choice = await saveOrDiscardDialog(context,
        title: 'Save certificate?',
        message: 'Do you want to save this certificate or discard it?');
    if (!mounted) return;
    if (choice == 'discard') {
      Navigator.of(context).pop();
    } else if (choice == 'save') {
      await _save();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _issuer.dispose();
    _reference.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickIssueDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _issueDate ?? DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _issueDate = picked);
  }

  Future<void> _pickExpiryDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _expiryDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_expiryDate == null) {
      showSnack(context, 'Pick an expiry date', isError: true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final Certificate base = (widget.certificate ??
            Certificate(id: '', name: '', expiryDate: _expiryDate!))
        .copyWith(
      name: _name.text.trim(),
      issuer: _issuer.text.trim().isEmpty ? null : _issuer.text.trim(),
      issueDate: _issueDate,
      clearIssueDate: _issueDate == null,
      expiryDate: _expiryDate,
      reference:
          _reference.text.trim().isEmpty ? null : _reference.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
    );

    try {
      final CertificateProvider provider =
          context.read<CertificateProvider>();
      if (widget.isEditing) {
        await provider.updateCertificate(base);
      } else {
        await provider.addCertificate(base);
      }
      if (!mounted) return;
      Navigator.of(context).pop();
      showSnack(context,
          widget.isEditing ? 'Certificate updated' : 'Certificate added');
    } on DataException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) => _onPop(didPop),
      child: Scaffold(
        appBar: AppBar(
          title:
              Text(widget.isEditing ? 'Edit certificate' : 'Add certificate'),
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
                    controller: _name,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Certificate name',
                      hintText: 'e.g. BOSIET, MIST, Medical',
                      prefixIcon: Icon(Icons.verified_outlined),
                    ),
                    validator: (String? v) =>
                        Validators.required(v, 'a certificate name'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _issuer,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Issuer (optional)',
                      prefixIcon: Icon(Icons.account_balance_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _DateTile(
                    label: 'Issue date (optional)',
                    value: _issueDate == null
                        ? 'Not set'
                        : Formatters.date(_issueDate!),
                    onTap: _pickIssueDate,
                    onClear: _issueDate == null
                        ? null
                        : () => setState(() => _issueDate = null),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _DateTile(
                    label: 'Expiry date',
                    value: _expiryDate == null
                        ? 'Required — tap to pick'
                        : Formatters.date(_expiryDate!),
                    onTap: _pickExpiryDate,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _reference,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Reference / number (optional)',
                      prefixIcon: Icon(Icons.tag_outlined),
                    ),
                  ),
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
                        : Text(widget.isEditing
                            ? 'Save changes'
                            : 'Add certificate'),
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
}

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
          prefixIcon: const Icon(Icons.event_outlined),
          suffixIcon: onClear != null
              ? IconButton(icon: const Icon(Icons.clear), onPressed: onClear)
              : const Icon(Icons.chevron_right),
        ),
        child: Text(value),
      ),
    );
  }
}
