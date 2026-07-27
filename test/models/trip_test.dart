import 'package:flutter_test/flutter_test.dart';
import 'package:the_pirate_portal/models/trip.dart';

void main() {
  group('Trip status', () {
    final DateTime now = DateTime(2026, 6, 15);
    Trip make({required DateTime start, DateTime? end}) => Trip(
          id: 't',
          vessel: 'Rig',
          startDate: start,
          endDate: end,
          dayRate: 100,
          currency: 'USD',
        );

    test('future when the start date is ahead of today', () {
      expect(make(start: DateTime(2026, 7, 1)).statusAsOf(now),
          TripStatus.future);
    });

    test('ongoing when started and not yet ended', () {
      expect(make(start: DateTime(2026, 6, 1)).statusAsOf(now),
          TripStatus.ongoing);
      expect(make(start: DateTime(2026, 6, 1), end: DateTime(2026, 6, 30))
          .statusAsOf(now), TripStatus.ongoing);
    });

    test('completed when the end date is in the past', () {
      expect(make(start: DateTime(2026, 5, 1), end: DateTime(2026, 5, 20))
          .statusAsOf(now), TripStatus.completed);
    });

    test('future trip reports zero days', () {
      // Far-future start so it's future relative to the real clock too.
      final Trip t = make(start: DateTime(2999, 1, 1));
      expect(t.days, 0);
    });
  });

  group('Trip', () {
    test('days is inclusive of both start and end date', () {
      final Trip trip = Trip(
        id: '1',
        vessel: 'Sea Rover',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 10),
        dayRate: 100,
        currency: 'USD',
      );
      expect(trip.days, 10);
    });

    test('single-day trip counts as one day', () {
      final Trip trip = Trip(
        id: '1',
        vessel: 'Sea Rover',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 1),
        dayRate: 100,
        currency: 'USD',
      );
      expect(trip.days, 1);
    });

    test('income is days multiplied by day rate', () {
      final Trip trip = Trip(
        id: '1',
        vessel: 'Sea Rover',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 5),
        dayRate: 250,
        currency: 'USD',
      );
      expect(trip.days, 5);
      expect(trip.income, 1250);
    });

    test('ongoing trip has no end date', () {
      final Trip trip = Trip(
        id: '1',
        vessel: 'Sea Rover',
        startDate: DateTime(2026, 1, 1),
        dayRate: 100,
        currency: 'USD',
      );
      expect(trip.isOngoing, isTrue);
    });

    test('round-trips through fromMap / toInsert', () {
      final Trip trip = Trip(
        id: 'abc',
        vessel: 'Deep Horizon',
        role: 'ROV Pilot',
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 28),
        dayRate: 480.5,
        currency: 'GBP',
        notes: 'North Sea',
      );
      final Map<String, dynamic> map = trip.toInsert()
        ..['id'] = trip.id
        ..['created_at'] = null;
      final Trip restored = Trip.fromMap(map);
      expect(restored.vessel, 'Deep Horizon');
      expect(restored.role, 'ROV Pilot');
      expect(restored.dayRate, 480.5);
      expect(restored.currency, 'GBP');
      expect(restored.startDate, DateTime(2026, 3, 1));
      expect(restored.endDate, DateTime(2026, 3, 28));
    });

    test('copyWith clearEndDate makes a trip ongoing', () {
      final Trip trip = Trip(
        id: '1',
        vessel: 'Sea Rover',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 10),
        dayRate: 100,
        currency: 'USD',
      );
      expect(trip.copyWith(clearEndDate: true).isOngoing, isTrue);
    });
  });
}
