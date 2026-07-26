/// Supabase connection configuration.
///
/// Fill in [_fallbackUrl] and [_fallbackAnonKey] with the values from your
/// Supabase project (Project Settings -> API), OR pass them at build/run time:
///
///   flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///               --dart-define=SUPABASE_ANON_KEY=eyJhbGci...
///
/// The `--dart-define` values take precedence over the fallbacks below, so you
/// can keep real keys out of source control while still having a value to run
/// with locally.
///
/// NOTE: The anon/publishable key is a *public* client key and is safe to ship
/// in a client app. Never put the `service_role` secret key here.
class SupabaseConfig {
  const SupabaseConfig._();

  // 👇 Paste your project values here (or use --dart-define, which overrides these).
  static const String _fallbackUrl = 'https://kizdcmolozdisgjyixiy.supabase.co';
  static const String _fallbackAnonKey = 'sb_publishable_9dfblnBeHzZ3A6RHMYj_jg_VcC5vuCL';

  static const String url =
      String.fromEnvironment('SUPABASE_URL', defaultValue: _fallbackUrl);

  static const String anonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: _fallbackAnonKey);

  /// Whether both values have been provided (and are not the placeholders).
  static bool get isConfigured =>
      url.isNotEmpty &&
      anonKey.isNotEmpty &&
      url != 'YOUR_SUPABASE_URL' &&
      anonKey != 'YOUR_SUPABASE_ANON_KEY';
}
