import 'package:flutter_test/flutter_test.dart';
import 'package:the_pirate_portal/models/trip.dart';
import 'package:the_pirate_portal/utils/currency_rates.dart';

void main() {
  group('CurrencyRates', () {
    test('USD is the identity', () {
      expect(CurrencyRates.toUsd(100, 'USD'), 100);
      expect(CurrencyRates.fromUsd(100, 'USD'), 100);
    });

    test('round-trips a non-USD currency', () {
      final double usd = CurrencyRates.toUsd(790, 'GBP');
      expect(usd, closeTo(1000, 0.001)); // 790 / 0.79
      expect(CurrencyRates.fromUsd(usd, 'GBP'), closeTo(790, 0.001));
    });

    test('unknown currency falls back to 1:1', () {
      expect(CurrencyRates.toUsd(50, 'XYZ'), 50);
    });
  });

  test('Trip.incomeUsd converts from the trip currency', () {
    final Trip gbp = Trip(
      id: 'g',
      vessel: 'North Sea',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 1, 10), // 10 days
      dayRate: 79, // £790 total
      currency: 'GBP',
    );
    expect(gbp.income, 790); // in GBP
    expect(gbp.incomeUsd, closeTo(1000, 0.001)); // converted to USD
  });
}
