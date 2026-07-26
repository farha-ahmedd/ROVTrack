import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/trip.dart';
import '../services/supabase_service.dart';

/// Data access for [Trip] records backed by the Supabase `trips` table.
/// Row-level security scopes every query to the signed-in user.
class TripRepository {
  TripRepository({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  final SupabaseClient _client;
  static const String _table = 'trips';

  String get _userId {
    final String? id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const DataException('You must be signed in to do that.');
    }
    return id;
  }

  Future<List<Trip>> fetchAll() async {
    try {
      final List<Map<String, dynamic>> rows = await _client
          .from(_table)
          .select()
          .order('start_date', ascending: false);
      return rows.map(Trip.fromMap).toList();
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not load trips. Please try again.');
    }
  }

  Future<Trip> create(Trip trip) async {
    try {
      final Map<String, dynamic> payload = trip.toInsert()
        ..['user_id'] = _userId;
      final Map<String, dynamic> row =
          await _client.from(_table).insert(payload).select().single();
      return Trip.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not save the trip. Please try again.');
    }
  }

  Future<Trip> update(Trip trip) async {
    try {
      final Map<String, dynamic> row = await _client
          .from(_table)
          .update(trip.toInsert())
          .eq('id', trip.id)
          .select()
          .single();
      return Trip.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not update the trip. Please try again.');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _client.from(_table).delete().eq('id', id);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not delete the trip. Please try again.');
    }
  }

  String _friendly(PostgrestException e) {
    if (e.code == '42P01') {
      return 'The trips table is missing. Run the setup SQL in Supabase first.';
    }
    return e.message;
  }
}
