import '../config/app_config.dart';

/// API endpoint paths. The base URL is resolved from [AppConfig] (environment
/// driven) — see app_config.dart to change where the backend lives.
class ApiConstants {
  ApiConstants._();

  /// Base URL, e.g. http://192.168.1.120:4000/api — configured in [AppConfig].
  static String get baseUrl => AppConfig.apiBaseUrl;

  static const String health = '/health';

  // Auth
  static const String authRegister = '/auth/register';
  static const String authLogin = '/auth/login';
  static const String authLogout = '/auth/logout';
  static const String authMe = '/auth/me';
  static const String authProfile = '/auth/profile';
  static const String authForgotPassword = '/auth/forgot-password';
  static const String authResetPassword = '/auth/reset-password';

  // Data
  static const String trips = '/trips';
  static const String transactions = '/transactions';
  static const String transactionCategories = '/transactions/categories';
  static const String monthly = '/monthly';
  static const String dashboard = '/dashboard';
  static const String settings = '/settings';
  static const String reportsSummary = '/reports/summary';
}
