import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_settings.dart';
import '../services/supabase_service.dart';

/// Data access for the per-user [AppSettings] row.
class SettingsRepository {
  SettingsRepository({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  final SupabaseClient _client;
  static const String _table = 'settings';

  String get _userId {
    final String? id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const DataException('You must be signed in to do that.');
    }
    return id;
  }

  /// Returns the user's settings, or null if they haven't set up yet.
  Future<AppSettings?> fetch() async {
    try {
      final Map<String, dynamic>? row =
          await _client.from(_table).select().maybeSingle();
      return row == null ? null : AppSettings.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not load settings. Please try again.');
    }
  }

  Future<AppSettings> save(AppSettings settings) async {
    try {
      final Map<String, dynamic> row = await _client
          .from(_table)
          .upsert(settings.toUpsert(_userId), onConflict: 'user_id')
          .select()
          .single();
      return AppSettings.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not save settings. Please try again.');
    }
  }

  String _friendly(PostgrestException e) {
    if (e.code == '42P01') {
      return 'The settings table is missing. Run the finance setup SQL first.';
    }
    return e.message;
  }
}
