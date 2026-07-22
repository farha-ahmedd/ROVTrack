import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/widgets/loading_widget.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/auth/screens/forgot_password_screen.dart';
import 'app_shell.dart';

/// The GoRouter must be created exactly once. If this provider watched
/// authProvider, every auth-state change would build a NEW router and remount
/// the whole navigation tree — wiping screen-local state (error messages,
/// loading flags, text fields). Instead we bridge auth changes into the
/// existing router via [refreshListenable], and the redirect reads the
/// current state with ref.read.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen<AuthState>(authProvider, (_, __) => refresh.value++);

  // Public routes reachable while logged out.
  const publicRoutes = {'/login', '/register', '/forgot-password'};

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final status = ref.read(authProvider).status;
      final location = state.matchedLocation;

      switch (status) {
        case AuthStateEnum.loading:
          return location == '/splash' ? null : '/splash';
        case AuthStateEnum.unauthenticated:
          // Allow any public auth route; otherwise send to login.
          return publicRoutes.contains(location) ? null : '/login';
        case AuthStateEnum.authenticated:
          // Bounce away from splash/auth screens into the app.
          return (location == '/splash' || publicRoutes.contains(location))
              ? '/'
              : null;
      }
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const Scaffold(
          body: LoadingWidget(message: 'Initializing...'),
        ),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(path: '/', builder: (_, __) => const AppShell()),
    ],
  );
});
