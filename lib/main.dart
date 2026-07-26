import 'package:flutter/material.dart';

import 'app.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!SupabaseService.isConfigured) {
    // Fail loudly but gracefully instead of crashing on a bad connection.
    runApp(const _SetupRequiredApp());
    return;
  }

  await SupabaseService.initialize();
  runApp(const PiratePortalApp());
}

/// Shown when the Supabase URL / anon key have not been provided yet.
class _SetupRequiredApp extends StatelessWidget {
  const _SetupRequiredApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The Pirate Portal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.ocean(),
      darkTheme: AppTheme.ocean(),
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: AppSpacing.maxContentWidth),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.settings_suggest_outlined, size: 72),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Supabase not configured',
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Add your Supabase Project URL and anon key in '
                      'lib/config/supabase_config.dart (or pass them with '
                      '--dart-define), then restart the app.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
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
