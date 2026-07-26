import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/finance_transaction.dart';
import '../services/supabase_service.dart';

/// Data access for [FinanceTransaction] records (RLS-scoped to the user).
class TransactionRepository {
  TransactionRepository({SupabaseClient? client})
      : _client = client ?? SupabaseService.client;

  final SupabaseClient _client;
  static const String _table = 'transactions';

  String get _userId {
    final String? id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const DataException('You must be signed in to do that.');
    }
    return id;
  }

  Future<List<FinanceTransaction>> fetchAll() async {
    try {
      final List<Map<String, dynamic>> rows =
          await _client.from(_table).select().order('date', ascending: false);
      return rows.map(FinanceTransaction.fromMap).toList();
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException(
          'Could not load transactions. Please try again.');
    }
  }

  Future<FinanceTransaction> create(FinanceTransaction txn) async {
    try {
      final Map<String, dynamic> payload = txn.toInsert()..['user_id'] = _userId;
      final Map<String, dynamic> row =
          await _client.from(_table).insert(payload).select().single();
      return FinanceTransaction.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not save the entry. Please try again.');
    }
  }

  Future<FinanceTransaction> update(FinanceTransaction txn) async {
    try {
      final Map<String, dynamic> row = await _client
          .from(_table)
          .update(txn.toInsert())
          .eq('id', txn.id)
          .select()
          .single();
      return FinanceTransaction.fromMap(row);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not update the entry. Please try again.');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _client.from(_table).delete().eq('id', id);
    } on PostgrestException catch (e) {
      throw DataException(_friendly(e));
    } catch (_) {
      throw const DataException('Could not delete the entry. Please try again.');
    }
  }

  String _friendly(PostgrestException e) {
    if (e.code == '42P01') {
      return 'The transactions table is missing. Run the finance setup SQL first.';
    }
    return e.message;
  }
}
