import 'package:flutter/foundation.dart';

import '../models/trip.dart';
import '../repositories/trip_repository.dart';
import '../services/supabase_service.dart';
import 'view_status.dart';

/// Owns the list of trips and exposes CRUD + dashboard aggregates.
class TripProvider extends ChangeNotifier {
  TripProvider({TripRepository? repository})
      : _repository = repository ?? TripRepository();

  final TripRepository _repository;

  ViewStatus _status = ViewStatus.initial;
  String? _errorMessage;
  List<Trip> _trips = <Trip>[];

  ViewStatus get status => _status;
  String? get errorMessage => _errorMessage;
  List<Trip> get trips => List<Trip>.unmodifiable(_trips);
  bool get isEmpty => _trips.isEmpty;

  /// Total inclusive days offshore across all trips.
  int get totalDaysOffshore =>
      _trips.fold(0, (int sum, Trip t) => sum + t.days);

  /// Income totals grouped by currency (offshore workers often mix currencies).
  Map<String, double> get incomeByCurrency {
    final Map<String, double> totals = <String, double>{};
    for (final Trip t in _trips) {
      totals.update(t.currency, (double v) => v + t.income,
          ifAbsent: () => t.income);
    }
    return totals;
  }

  int get ongoingCount => _trips.where((Trip t) => t.isOngoing).length;

  Future<void> load() async {
    _status = ViewStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _trips = await _repository.fetchAll();
      _status = ViewStatus.ready;
    } on DataException catch (e) {
      _errorMessage = e.message;
      _status = ViewStatus.error;
    }
    notifyListeners();
  }

  /// Clears in-memory state (e.g. on sign-out) so the next user starts clean.
  void reset() {
    _trips = <Trip>[];
    _status = ViewStatus.initial;
    _errorMessage = null;
    notifyListeners();
  }

  Future<Trip> addTrip(Trip trip) async {
    final Trip created = await _repository.create(trip);
    _trips = <Trip>[..._trips, created]..sort(_byStartDateDesc);
    notifyListeners();
    return created;
  }

  Future<Trip> updateTrip(Trip trip) async {
    final Trip updated = await _repository.update(trip);
    _trips = _trips
        .map((Trip t) => t.id == updated.id ? updated : t)
        .toList()
      ..sort(_byStartDateDesc);
    notifyListeners();
    return updated;
  }

  /// Whether the user already has an ongoing trip (optionally excluding one).
  bool hasOngoingTrip({String? excludingId}) =>
      _trips.any((Trip t) => t.isOngoing && t.id != excludingId);

  Future<void> deleteTrip(String id) async {
    await _repository.delete(id);
    _trips = _trips.where((Trip t) => t.id != id).toList();
    notifyListeners();
  }

  int _byStartDateDesc(Trip a, Trip b) => b.startDate.compareTo(a.startDate);
}
