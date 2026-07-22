/// app_config.dart
/// Centralized, environment-driven configuration. Nothing about *where* the
/// backend lives is hardcoded anywhere else in the app — change it here (or,
/// better, pass it at build/run time) and the whole app follows.
///
/// The API base URL is read from a compile-time `--dart-define`, so you never
/// edit source to point at a different server:
///
///   Physical phone on the same Wi-Fi (default):
///     flutter run --dart-define=API_BASE_URL=http://192.168.1.120:4000/api
///
///   Android emulator (host loopback):
///     flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api
///
///   USB cable via `adb reverse tcp:4000 tcp:4000`:
///     flutter run --dart-define=API_BASE_URL=http://localhost:4000/api
///
///   Production (deployed backend):
///     flutter build apk --dart-define=API_BASE_URL=https://api.yourdomain.com/api
///
/// If no define is supplied, we fall back to [_defaultBaseUrl] below — set this
/// to your computer's current LAN IP so a phone on the same Wi-Fi works out of
/// the box. Find it with `ipconfig` (Windows) / `ifconfig` (macOS/Linux).
class AppConfig {
  AppConfig._();

  /// Default LAN address of the dev backend. Update to match your machine's IP
  /// (the value below was your LAN IP at project setup time).
  static const String _defaultBaseUrl = 'http://192.168.1.120:4000/api';

  /// The active API base URL. Override with `--dart-define=API_BASE_URL=...`.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultBaseUrl,
  );

  /// Network timeout for requests.
  static const Duration requestTimeout = Duration(seconds: 15);
}
