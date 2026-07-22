import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/monthly_income.dart';

final monthlyProvider =
    AsyncNotifierProvider<MonthlyNotifier, List<MonthlyIncome>>(
  MonthlyNotifier.new,
);

class MonthlyNotifier extends AsyncNotifier<List<MonthlyIncome>> {
  @override
  Future<List<MonthlyIncome>> build() => _fetch();

  Future<List<MonthlyIncome>> _fetch() async {
    final api = ref.read(apiClientProvider);
    return api.get(
      ApiConstants.monthly,
      fromJson: (data) =>
          (data as List).map((e) => MonthlyIncome.fromJson(e)).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> creditMonth(int year, int month) async {
    final api = ref.read(apiClientProvider);
    await api.post(
      '${ApiConstants.monthly}/$year/$month/credit',
      fromJson: (data) => data,
    );
    await refresh();
  }
}
