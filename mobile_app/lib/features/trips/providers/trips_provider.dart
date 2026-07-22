import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';
import '../models/trip.dart';

final tripsProvider = AsyncNotifierProvider<TripsNotifier, List<Trip>>(
  TripsNotifier.new,
);

class TripsNotifier extends AsyncNotifier<List<Trip>> {
  @override
  Future<List<Trip>> build() => _fetch();

  Future<List<Trip>> _fetch() async {
    final api = ref.read(apiClientProvider);
    return api.get(
      ApiConstants.trips,
      fromJson: (data) =>
          (data as List).map((e) => Trip.fromJson(e)).toList(),
    );
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> createTrip(Map<String, dynamic> body) async {
    final api = ref.read(apiClientProvider);
    await api.post(
      ApiConstants.trips,
      body: body,
      fromJson: (data) => Trip.fromJson(data),
    );
    await refresh();
  }

  Future<void> updateTrip(int id, Map<String, dynamic> body) async {
    final api = ref.read(apiClientProvider);
    await api.put(
      '${ApiConstants.trips}/$id',
      body: body,
      fromJson: (data) => Trip.fromJson(data),
    );
    await refresh();
  }

  Future<void> deleteTrip(int id) async {
    final api = ref.read(apiClientProvider);
    await api.delete(
      '${ApiConstants.trips}/$id',
      fromJson: (data) => data,
    );
    await refresh();
  }
}
