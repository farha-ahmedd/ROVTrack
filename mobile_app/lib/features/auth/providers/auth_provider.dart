import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/app_logger.dart';
import '../services/auth_service.dart';
import '../models/auth_state.dart';

// User-scoped data providers that must be reset whenever the signed-in user
// changes. They are keep-alive (cached for the app's lifetime), so without an
// explicit reset a new session would keep the previous user's data — or show
// nothing until manually refreshed. Imported here only to invalidate them.
import '../../dashboard/providers/dashboard_provider.dart';
import '../../trips/providers/trips_provider.dart';
import '../../transactions/providers/transactions_provider.dart';
import '../../monthly/providers/monthly_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../reports/providers/reports_provider.dart';

enum AuthStateEnum { loading, unauthenticated, authenticated }

class AuthState {
  final AuthStateEnum status;
  final User? user;

  const AuthState({
    this.status = AuthStateEnum.loading,
    this.user,
  });

  AuthState copyWith({AuthStateEnum? status, User? user}) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
    );
  }
}

/// Owns authentication state for the whole app. On startup it checks secure
/// storage for a JWT and validates it against the backend (/auth/me), which is
/// what keeps the user logged in across app restarts.
class AuthNotifier extends StateNotifier<AuthState> {
  final Ref _ref;
  final AuthService _authService;

  AuthNotifier(this._ref, this._authService) : super(const AuthState()) {
    bootstrap();
  }

  /// Drop every cached user-scoped provider so the next read refetches for the
  /// current session. Called on login, register, and logout — this is what makes
  /// data (trips, transactions, dashboard, etc.) correctly follow the account.
  void _clearUserData() {
    _ref.invalidate(dashboardProvider);
    _ref.invalidate(tripsProvider);
    _ref.invalidate(transactionsProvider);
    _ref.invalidate(transactionFiltersProvider);
    _ref.invalidate(categoriesProvider);
    _ref.invalidate(monthlyProvider);
    _ref.invalidate(settingsProvider);
    _ref.invalidate(reportsProvider);
  }

  /// Restore session on launch: a stored token that still resolves to a user
  /// means "authenticated"; anything else means "show login".
  Future<void> bootstrap() async {
    state = state.copyWith(status: AuthStateEnum.loading);
    try {
      final token = await _authService.currentToken();
      if (token == null || token.isEmpty) {
        state = const AuthState(status: AuthStateEnum.unauthenticated);
        return;
      }
      final user = await _authService.getMe();
      AppLogger.info('Auth', 'session restored for ${user.email}');
      state = AuthState(status: AuthStateEnum.authenticated, user: user);
    } catch (e) {
      // Token missing/expired/invalid, or server unreachable → treat as logged out.
      AppLogger.info('Auth', 'no valid session ($e)');
      state = const AuthState(status: AuthStateEnum.unauthenticated);
    }
  }

  /// Throws on failure — the calling screen owns error display.
  Future<void> login(String email, String password) async {
    AppLogger.info('Auth', 'login requested for "$email"');
    final res = await _authService.login(email, password);
    _clearUserData();
    state = AuthState(status: AuthStateEnum.authenticated, user: res.user);
  }

  /// Throws on failure — see [login].
  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    double initialBalance = 0,
    String currencySymbol = '\$',
  }) async {
    AppLogger.info('Auth', 'register requested for "$email"');
    final res = await _authService.register(
      fullName: fullName,
      email: email,
      password: password,
      phone: phone,
      initialBalance: initialBalance,
      currencySymbol: currencySymbol,
    );
    _clearUserData();
    state = AuthState(status: AuthStateEnum.authenticated, user: res.user);
  }

  Future<void> logout() async {
    AppLogger.info('Auth', 'logout');
    await _authService.logout();
    _clearUserData();
    state = const AuthState(status: AuthStateEnum.unauthenticated);
  }

  /// Refresh the cached user after a profile edit.
  void setUser(User user) {
    state = state.copyWith(status: AuthStateEnum.authenticated, user: user);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref, ref.read(authServiceProvider));
});
