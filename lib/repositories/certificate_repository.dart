import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/certificate.dart';
import '../services/supabase_service.dart';

/// Data access for [Certificate] records backed by the Supabase
/// `certificates` table. Row-level security scopes queries to the user.
class CertificateRepository {
  CertificateRepository({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  final SupabaseClient _client;
  static const String _table = 'certificates';

  String get _userId {
    final String? id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const DataException('You must be signed in to do that.');
    }
    return id;
  }

  Future<List<Certificate>> fetchAll() async {
    try {
      final List<Map<String, dynamic>> rows = await _client
          .from(_table)
          .select()
          .order('expiry_date', ascending: true);
      return rows.map(Certificate.fromMap).toList();
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not load certificates. Please try again.');
    }
  }

  Future<Certificate> create(Certificate certificate) async {
    try {
      final Map<String, dynamic> payload = certificate.toInsert()
        ..['user_id'] = _userId;
      final Map<String, dynamic> row =
          await _client.from(_table).insert(payload).select().single();
      return Certificate.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not save the certificate. Please try again.');
    }
  }

  Future<Certificate> update(Certificate certificate) async {
    try {
      final Map<String, dynamic> row = await _client
          .from(_table)
          .update(certificate.toInsert())
          .eq('id', certificate.id)
          .select()
          .single();
      return Certificate.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not update the certificate. Please try again.');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _client.from(_table).delete().eq('id', id);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not delete the certificate. Please try again.');
    }
  }

  String _friendly(PostgrestException e) {
    if (e.code == '42P01') {
      return 'The certificates table is missing. Run the setup SQL in Supabase first.';
    }
    return e.message;
  }
}
