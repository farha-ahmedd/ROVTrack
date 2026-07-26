import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/app_settings.dart';
import '../../providers/app_lock_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/finance_provider.dart';
import '../../services/supabase_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/feedback.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _toggleLock(BuildContext context, bool enable) async {
    final AppLockProvider lock = context.read<AppLockProvider>();
    if (enable) {
      final _PinSetupResult? result = await showDialog<_PinSetupResult>(
        context: context,
        builder: (_) => const _PinSetupDialog(),
      );
      if (result == null || !context.mounted) return;
      final bool biometricAvailable = await lock.service.canUseBiometrics();
      await lock.enable(
        pin: result.pin,
        useBiometrics: result.useBiometrics && biometricAvailable,
      );
      if (context.mounted) showSnack(context, 'App lock enabled');
    } else {
      final bool ok = await confirmDialog(
        context,
        title: 'Turn off app lock?',
        message: 'You will no longer need a PIN to open the app.',
        confirmLabel: 'Turn off',
        destructive: false,
      );
      if (!ok || !context.mounted) return;
      await lock.disable();
      if (context.mounted) showSnack(context, 'App lock disabled');
    }
  }

  Future<void> _saveSettings(BuildContext context, AppSettings next) async {
    try {
      await context.read<FinanceProvider>().saveSettings(next);
      if (context.mounted) showSnack(context, 'Saved');
    } on DataException catch (e) {
      if (context.mounted) showSnack(context, e.message, isError: true);
    }
  }

  Future<void> _editCurrency(BuildContext context, AppSettings st) async {
    final String? picked = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => SimpleDialog(
        title: const Text('Base currency'),
        children: kSupportedCurrencies
            .map((String c) => ListTile(
                  title: Text(c),
                  trailing: c == st.baseCurrency
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.of(ctx).pop(c),
                ))
            .toList(),
      ),
    );
    if (picked != null && picked != st.baseCurrency && context.mounted) {
      await _saveSettings(context, st.copyWith(baseCurrency: picked));
    }
  }

  Future<void> _editInitialBalance(BuildContext context, AppSettings st) async {
    final TextEditingController controller = TextEditingController(
        text: st.initialBalance == 0 ? '' : st.initialBalance.toString());
    final double? result = await showDialog<double>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Starting balance'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d{0,2}')),
          ],
          decoration: const InputDecoration(labelText: 'Amount'),
        ),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(ctx)
                .pop(double.tryParse(controller.text.trim()) ?? 0),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result != null && context.mounted) {
      await _saveSettings(context, st.copyWith(initialBalance: result));
    }
  }

  Future<void> _editTrackingStart(BuildContext context, AppSettings st) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: st.trackingStart,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Tracking start month',
    );
    if (picked != null && context.mounted) {
      await _saveSettings(
          context, st.copyWith(trackingStart: DateTime(picked.year, picked.month, 1)));
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final bool ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: 'You can sign back in anytime.',
      confirmLabel: 'Sign out',
      destructive: false,
    );
    if (!ok || !context.mounted) return;
    try {
      await context.read<AuthProvider>().signOut();
    } on AuthFailure catch (e) {
      if (context.mounted) showSnack(context, e.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final AppLockProvider lock = context.watch<AppLockProvider>();
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        children: <Widget>[
          const _SectionLabel('Account'),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Signed in as'),
            subtitle: Text(auth.email ?? 'Unknown'),
          ),
          const Divider(height: AppSpacing.lg),
          const _SectionLabel('Finances'),
          Builder(builder: (BuildContext context) {
            final FinanceProvider finance = context.watch<FinanceProvider>();
            final AppSettings st = finance.settings;
            return Column(
              children: <Widget>[
                ListTile(
                  leading: const Icon(Icons.attach_money),
                  title: const Text('Base currency'),
                  subtitle: Text(st.baseCurrency),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editCurrency(context, st),
                ),
                ListTile(
                  leading: const Icon(Icons.account_balance_outlined),
                  title: const Text('Starting balance'),
                  subtitle: Text(
                      Formatters.money(st.initialBalance, st.baseCurrency)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editInitialBalance(context, st),
                ),
                ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Tracking since'),
                  subtitle: Text(Formatters.monthYear(st.trackingStart)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _editTrackingStart(context, st),
                ),
              ],
            );
          }),
          const Divider(height: AppSpacing.lg),
          const _SectionLabel('Security'),
          SwitchListTile(
            secondary: const Icon(Icons.lock_outline),
            title: const Text('App lock'),
            subtitle: Text(lock.isEnabled
                ? 'Require a PIN${lock.biometricPreferred ? ' or biometrics' : ''} to open the app'
                : 'Protect the app with a PIN or biometrics'),
            value: lock.isEnabled,
            onChanged: (bool v) => _toggleLock(context, v),
          ),
          const Divider(height: AppSpacing.lg),
          ListTile(
            leading: Icon(Icons.logout, color: theme.colorScheme.error),
            title: Text('Sign out',
                style: TextStyle(color: theme.colorScheme.error)),
            onTap: () => _signOut(context),
          ),
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Text(
              'The Pirate Portal',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.xs),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _PinSetupResult {
  const _PinSetupResult(this.pin, this.useBiometrics);
  final String pin;
  final bool useBiometrics;
}

class _PinSetupDialog extends StatefulWidget {
  const _PinSetupDialog();

  @override
  State<_PinSetupDialog> createState() => _PinSetupDialogState();
}

class _PinSetupDialogState extends State<_PinSetupDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _confirm = TextEditingController();
  bool _useBiometrics = true;

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(_PinSetupResult(_pin.text, _useBiometrics));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set a PIN'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: const InputDecoration(
                labelText: 'PIN (4–8 digits)',
                counterText: '',
              ),
              validator: (String? v) =>
                  (v ?? '').length < 4 ? 'At least 4 digits' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _confirm,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: const InputDecoration(
                labelText: 'Confirm PIN',
                counterText: '',
              ),
              validator: (String? v) =>
                  v != _pin.text ? 'PINs do not match' : null,
            ),
            const SizedBox(height: AppSpacing.sm),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _useBiometrics,
              onChanged: (bool? v) =>
                  setState(() => _useBiometrics = v ?? false),
              title: const Text('Use biometrics if available'),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Enable')),
      ],
    );
  }
}
