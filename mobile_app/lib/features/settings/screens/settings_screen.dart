import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/error_widget.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _currencyController;
  late TextEditingController _symbolController;
  late TextEditingController _balanceController;
  late TextEditingController _timezoneController;
  bool _saving = false;
  bool _initialized = false;

  @override
  void dispose() {
    if (_initialized) {
      _currencyController.dispose();
      _symbolController.dispose();
      _balanceController.dispose();
      _timezoneController.dispose();
    }
    super.dispose();
  }

  void _initControllers(settings) {
    if (!_initialized) {
      _currencyController = TextEditingController(text: settings.currency);
      _symbolController = TextEditingController(text: settings.currencySymbol);
      _balanceController =
          TextEditingController(text: settings.initialBalance.toString());
      _timezoneController = TextEditingController(text: settings.timezone);
      _initialized = true;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(settingsProvider.notifier).updateSettings({
        'currency': _currencyController.text,
        'currency_symbol': _symbolController.text,
        'initial_balance': double.parse(_balanceController.text),
        'timezone': _timezoneController.text,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Settings saved')),
        );
      }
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
    final settingsState = ref.watch(settingsProvider);
    final authState = ref.watch(authProvider);

    return settingsState.when(
      loading: () => const LoadingWidget(message: 'Loading settings...'),
      error: (error, _) => AppErrorWidget(
        message: error.toString(),
        onRetry: () => ref.read(settingsProvider.notifier).refresh(),
      ),
      data: (settings) {
        _initControllers(settings);

        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Settings',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Signed in as ${authState.user?.fullName ?? authState.user?.email ?? ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            Form(
              key: _formKey,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.border.withOpacity(0.5),
                    width: 0.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _currencyController,
                            decoration:
                                const InputDecoration(labelText: 'Currency code'),
                            maxLength: 3,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _symbolController,
                            decoration:
                                const InputDecoration(labelText: 'Symbol'),
                            maxLength: 3,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _balanceController,
                      decoration: const InputDecoration(
                        labelText: 'Initial balance',
                        helperText: 'Baseline for all transactions',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true),
                      validator: (v) {
                        if (v == null || double.tryParse(v) == null) {
                          return 'Invalid number';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _timezoneController,
                      decoration:
                          const InputDecoration(labelText: 'Timezone'),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined, size: 18),
                        label: Text(_saving ? 'Saving...' : 'Save Settings'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.border.withOpacity(0.5),
                  width: 0.5,
                ),
              ),
              child: ListTile(
                leading: const Icon(Icons.logout, color: AppColors.loss),
                title: const Text('Sign Out'),
                subtitle: const Text(
                  'Log out of your account',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
                onTap: () => _confirmLogout(context),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'ROVTrack v1.0.0',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted.withOpacity(0.5),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authProvider.notifier).logout();
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.loss),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
