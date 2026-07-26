import 'package:flutter_test/flutter_test.dart';
import 'package:the_pirate_portal/models/allowance.dart';
import 'package:the_pirate_portal/models/app_settings.dart';
import 'package:the_pirate_portal/models/finance_transaction.dart';
import 'package:the_pirate_portal/models/trip.dart';
import 'package:the_pirate_portal/utils/income_calculator.dart';

void main() {
  final AppSettings settings = AppSettings(
    initialBalance: 1000,
    baseCurrency: 'USD',
    trackingStart: DateTime(2026, 1, 1),
  );

  // Trip A: 20 Jan – 10 Feb, $100/day, $500 allowance.
  final Trip tripA = Trip(
    id: 'A',
    vessel: 'Rig A',
    startDate: DateTime(2026, 1, 20),
    endDate: DateTime(2026, 2, 10),
    dayRate: 100,
    currency: 'USD',
    allowances: const <Allowance>[Allowance(label: 'Mob', amount: 500)],
  );

  // Trip B: ongoing from 1 Mar, $200/day.
  final Trip tripB = Trip(
    id: 'B',
    vessel: 'Rig B',
    startDate: DateTime(2026, 3, 1),
    dayRate: 200,
    currency: 'USD',
  );

  final DateTime now = DateTime(2026, 3, 15);

  group('workingDaysInMonth', () {
    test('splits a cross-month trip correctly', () {
      expect(tripA.workingDaysInMonth(DateTime(2026, 1, 1)), 12); // 20..31
      expect(tripA.workingDaysInMonth(DateTime(2026, 2, 1)), 10); // 1..10
      expect(tripA.workingDaysInMonth(DateTime(2026, 3, 1)), 0);
    });

    test('ongoing trip counts up to today', () {
      expect(tripB.workingDaysInMonth(DateTime(2026, 3, 1)), 15); // via now? uses DateTime.now
    }, skip: 'depends on real clock; covered by summarize test with injected now');
  });

  group('monthlyIncome', () {
    test('day-rate + allowance attributed per month', () {
      final MonthlyMap income =
          FinanceCalculator.monthlyIncome(<Trip>[tripA, tripB], settings,
              upTo: now);
      expect(income[DateTime(2026, 1, 1)], 1700); // 12*100 + 500
      expect(income[DateTime(2026, 2, 1)], 1000); // 10*100
      expect(income[DateTime(2026, 3, 1)], 3000); // 15*200
    });

    test('allowance for pre-tracking trip clamps to first tracked month', () {
      final Trip old = Trip(
        id: 'old',
        vessel: 'Old',
        startDate: DateTime(2025, 11, 5),
        endDate: DateTime(2025, 11, 20),
        dayRate: 50,
        currency: 'USD',
        allowances: const <Allowance>[Allowance(label: 'Mob', amount: 300)],
      );
      final MonthlyMap income =
          FinanceCalculator.monthlyIncome(<Trip>[old], settings, upTo: now);
      // Working days are all pre-tracking (not counted), allowance -> Jan 2026.
      expect(income[DateTime(2026, 1, 1)], 300);
    });
  });

  group('summarize (auto-banked trips)', () {
    // Completed tripA is auto-banked: income = 22 days*100 + 500 = 2700.
    final List<FinanceTransaction> txns = <FinanceTransaction>[
      FinanceTransaction(
        id: 't1',
        amount: 2700,
        type: TransactionType.incomeCredit,
        category: 'Trip income',
        date: DateTime(2026, 2, 10),
        linkedTripId: 'A',
      ),
      FinanceTransaction(
        id: 't2',
        amount: 300,
        type: TransactionType.expense,
        category: 'Food & Meals',
        date: DateTime(2026, 2, 5),
      ),
    ];

    final FinanceSummary s = FinanceCalculator.summarize(
      trips: <Trip>[tripA, tripB],
      transactions: txns,
      settings: settings,
      now: now,
    );

    test('tripA income is day-rate*days + allowances', () {
      expect(tripA.income, 2700); // 22 days * 100 + 500
    });

    test('balance = initial + signed transactions', () {
      expect(s.currentBalance, 3400); // 1000 + 2700 - 300
    });

    test('earnings figures', () {
      expect(s.thisMonthEarnings, 3000);
      expect(s.previousMonthEarnings, 1000);
      expect(s.previousMonthPaid, 2700); // banked in Feb
      expect(s.totalAccumulatedIncome, 5700);
      expect(s.totalIncomeReceived, 2700);
      expect(s.totalExpenses, 300);
      expect(s.netProfit, 5400);
      expect(s.activeTrips, 1);
    });

    test('pending = accumulated earned minus banked (ongoing trip)', () {
      expect(s.pendingIncome, 3000); // tripB ongoing, not yet banked
      expect(s.dueMonths, isEmpty);
    });
  });

  group('expenseBreakdown', () {
    test('groups current-month spend by category', () {
      final List<FinanceTransaction> txns = <FinanceTransaction>[
        FinanceTransaction(
          id: 'a',
          amount: 100,
          type: TransactionType.expense,
          category: 'Food & Meals',
          date: DateTime(2026, 3, 3),
        ),
        FinanceTransaction(
          id: 'b',
          amount: 50,
          type: TransactionType.expense,
          category: 'Travel',
          date: DateTime(2026, 3, 4),
        ),
        FinanceTransaction(
          id: 'c',
          amount: 999,
          type: TransactionType.expense,
          category: 'Food & Meals',
          date: DateTime(2026, 2, 1), // different month, excluded
        ),
      ];
      final Map<String, double> breakdown = FinanceCalculator.expenseBreakdown(
          txns, DateTime(2026, 3, 10));
      expect(breakdown['Food & Meals'], 100);
      expect(breakdown['Travel'], 50);
      expect(breakdown.containsKey('Accommodation'), isFalse);
    });
  });

  group('balanceSeries', () {
    test('ends at the current balance and spans the window', () {
      final List<FinanceTransaction> txns = <FinanceTransaction>[
        FinanceTransaction(
          id: 'x',
          amount: 200,
          type: TransactionType.expense,
          category: 'Personal',
          date: DateTime(2026, 3, 10),
        ),
      ];
      final List<MapEntry<DateTime, double>> series =
          FinanceCalculator.balanceSeries(txns, settings, days: 30, now: now);
      expect(series.length, 30);
      expect(series.last.value, 800); // 1000 - 200
      expect(series.first.value, 1000); // before the expense
    });
  });
}
