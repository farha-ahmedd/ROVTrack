import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/app_settings.dart';

final settingsProvider =
    AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() => _fetch();

  Future<AppSettings> _fetch() async {
    final api = ref.read(apiClientProvider);
    return api.get(
      ApiConstants.settings,
      fromJson: (data) => AppSettings.fromJson(data),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> updateSettings(Map<String, dynamic> body) async {
    final api = ref.read(apiClientProvider);
    final updated = await api.put(
      ApiConstants.settings,
      body: body,
      fromJson: (data) => AppSettings.fromJson(data),
    );
    state = AsyncData(updated);
  }
}
