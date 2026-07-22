import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/dashboard_data.dart';

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardData>(
  DashboardNotifier.new,
);

class DashboardNotifier extends AsyncNotifier<DashboardData> {
  @override
  Future<DashboardData> build() => _fetch();

  Future<DashboardData> _fetch() async {
    final api = ref.read(apiClientProvider);
    return api.get(
      ApiConstants.dashboard,
      fromJson: (data) => DashboardData.fromJson(data),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> creditSalary(int year, int month) async {
    final api = ref.read(apiClientProvider);
    await api.post(
      '${ApiConstants.monthly}/$year/$month/credit',
      fromJson: (data) => data,
    );
    await refresh();
  }
}
