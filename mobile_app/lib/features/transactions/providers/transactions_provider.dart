import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/transaction.dart';

class TransactionFilters {
  final String? type;
  final String? category;
  final String? month;
  final String? year;

  const TransactionFilters({this.type, this.category, this.month, this.year});

  Map<String, dynamic> toQueryParams() {
    final params = <String, dynamic>{};
    if (type != null && type!.isNotEmpty) params['type'] = type;
    if (category != null && category!.isNotEmpty) params['category'] = category;
    if (month != null && month!.isNotEmpty) params['month'] = month;
    if (year != null && year!.isNotEmpty) params['year'] = year;
    return params;
  }

  TransactionFilters copyWith({
    String? type,
    String? category,
    String? month,
    String? year,
  }) {
    return TransactionFilters(
      type: type ?? this.type,
      category: category ?? this.category,
      month: month ?? this.month,
      year: year ?? this.year,
    );
  }
}

final transactionFiltersProvider =
    StateProvider<TransactionFilters>((ref) => const TransactionFilters());

final transactionsProvider =
    AsyncNotifierProvider<TransactionsNotifier, List<Transaction>>(
  TransactionsNotifier.new,
);

class TransactionsNotifier extends AsyncNotifier<List<Transaction>> {
  @override
  Future<List<Transaction>> build() => _fetch();

  Future<List<Transaction>> _fetch() async {
    final api = ref.read(apiClientProvider);
    final filters = ref.watch(transactionFiltersProvider);
    return api.get(
      ApiConstants.transactions,
      queryParameters: filters.toQueryParams(),
      fromJson: (data) =>
          (data as List).map((e) => Transaction.fromJson(e)).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> createTransaction(Map<String, dynamic> body) async {
    final api = ref.read(apiClientProvider);
    await api.post(
      ApiConstants.transactions,
      body: body,
      fromJson: (data) => Transaction.fromJson(data),
    );
    await refresh();
  }

  Future<void> updateTransaction(int id, Map<String, dynamic> body) async {
    final api = ref.read(apiClientProvider);
    await api.put(
      '${ApiConstants.transactions}/$id',
      body: body,
      fromJson: (data) => Transaction.fromJson(data),
    );
    await refresh();
  }

  Future<void> deleteTransaction(int id) async {
    final api = ref.read(apiClientProvider);
    await api.delete(
      '${ApiConstants.transactions}/$id',
      fromJson: (data) => data,
    );
    await refresh();
  }
}

final categoriesProvider = FutureProvider<List<String>>((ref) async {
  final api = ref.read(apiClientProvider);
  return api.get(
    ApiConstants.transactionCategories,
    fromJson: (data) => (data as List).map((e) => e.toString()).toList(),
  );
});
