import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Thin wrapper around Supabase initialisation and the shared client.
class SupabaseService {
  const SupabaseService._();

  /// Initialises Supabase. Must be called once before [client] is used.
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      // The public client key. `publishableKey` accepts both the newer
      // `sb_publishable_...` keys and legacy anon JWTs.
      publishableKey: SupabaseConfig.anonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;

  static GoTrueClient get auth => client.auth;

  static bool get isConfigured => SupabaseConfig.isConfigured;
}

/// A user-facing error raised by the data layer. The [message] is safe to show
/// directly in the UI.
class DataException implements Exception {
  const DataException(this.message);
  final String message;

  @override
  String toString() => message;
}
