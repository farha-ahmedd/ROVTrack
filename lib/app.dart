import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'providers/app_lock_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/certificate_provider.dart';
import 'providers/finance_provider.dart';
import 'providers/rov_state_provider.dart';
import 'providers/trip_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_shell.dart';
import 'screens/lock/lock_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/feedback.dart';
import 'widgets/state_views.dart';

/// Root of the app once Supabase has been initialised.
class PiratePortalApp extends StatelessWidget {
  const PiratePortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider<AppLockProvider>(
            create: (_) => AppLockProvider()..load()),
        ChangeNotifierProvider<TripProvider>(create: (_) => TripProvider()),
        ChangeNotifierProvider<CertificateProvider>(
            create: (_) => CertificateProvider()),
        ChangeNotifierProvider<RovStateProvider>(
            create: (_) => RovStateProvider()),
        // Finance reads the current trips, so it rebuilds when trips change.
        ChangeNotifierProxyProvider<TripProvider, FinanceProvider>(
          create: (_) => FinanceProvider(),
          update: (_, TripProvider trips, FinanceProvider? finance) =>
              (finance ?? FinanceProvider())..updateTrips(trips.trips),
        ),
      ],
      child: MaterialApp(
        title: 'The Pirate Portal',
        debugShowCheckedModeBanner: false,
        navigatorKey: rootNavigatorKey,
        theme: AppTheme.ocean(),
        darkTheme: AppTheme.ocean(),
        home: const _AppGate(),
      ),
    );
  }
}

/// Decides which top-level screen to show based on auth + lock state, and
/// re-locks the app when it is backgrounded.
class _AppGate extends StatefulWidget {
  const _AppGate();

  @override
  State<_AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<_AppGate> with WidgetsBindingObserver {
  bool _wasAuthenticated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _wasAuthenticated = context.read<AuthProvider>().isAuthenticated;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-lock whenever the app leaves the foreground.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      context.read<AppLockProvider>().lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final AppLockProvider lock = context.watch<AppLockProvider>();

    // Clear in-memory data when the user signs out.
    if (_wasAuthenticated && !auth.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<TripProvider>().reset();
        context.read<CertificateProvider>().reset();
        context.read<FinanceProvider>().reset();
      });
    }
    _wasAuthenticated = auth.isAuthenticated;

    if (!auth.isAuthenticated) return const LoginScreen();

    if (!lock.isInitialised) {
      return const Scaffold(body: LoadingView());
    }

    if (lock.isEnabled && lock.isLocked) return const LockScreen();

    return const HomeShell();
  }
}
