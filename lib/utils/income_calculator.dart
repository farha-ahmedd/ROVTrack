import '../models/app_settings.dart';
import '../models/finance_transaction.dart';
import '../models/trip.dart';
import 'currency_rates.dart';

/// A month-keyed amount, e.g. income or expenses per month.
typedef MonthlyMap = Map<DateTime, double>;

/// Immutable snapshot of all derived financial figures.
class FinanceSummary {
  const FinanceSummary({
    required this.currentBalance,
    required this.thisMonthEarnings,
    required this.previousMonthEarnings,
    required this.previousMonthPaid,
    required this.totalExpenses,
    required this.netProfit,
    required this.pendingIncome,
    required this.totalAccumulatedIncome,
    required this.totalIncomeReceived,
    required this.activeTrips,
    required this.monthlyIncome,
    required this.dueMonths,
    required this.baseCurrency,
  });

  final double currentBalance;
  final double thisMonthEarnings;
  final double previousMonthEarnings;
  final double previousMonthPaid;
  final double totalExpenses;
  final double netProfit;
  final double pendingIncome;
  final double totalAccumulatedIncome;
  final double totalIncomeReceived;
  final int activeTrips;

  /// Earned income per month (first-of-month key) since tracking began.
  final MonthlyMap monthlyIncome;

  /// Past months (before this month) with income that hasn't been credited yet.
  final List<DateTime> dueMonths;

  final String baseCurrency;
}

/// Pure functions that turn trips + transactions + settings into figures.
/// No side effects — fully unit-testable.
class FinanceCalculator {
  const FinanceCalculator._();

  static DateTime firstOfMonth(DateTime d) => DateTime(d.year, d.month, 1);
  static DateTime addMonths(DateTime m, int n) => DateTime(m.year, m.month + n, 1);

  /// Inclusive list of first-of-month dates from [start] to [end].
  static List<DateTime> monthsBetween(DateTime start, DateTime end) {
    final DateTime a = firstOfMonth(start);
    final DateTime b = firstOfMonth(end);
    if (b.isBefore(a)) return <DateTime>[];
    final List<DateTime> out = <DateTime>[];
    for (DateTime m = a; !m.isAfter(b); m = addMonths(m, 1)) {
      out.add(m);
    }
    return out;
  }

  /// Earned income per month (day-rate × working days + attributed allowances),
  /// for every month from tracking start through [upTo] (defaults to now).
  static MonthlyMap monthlyIncome(
    List<Trip> trips,
    AppSettings settings, {
    DateTime? upTo,
  }) {
    final DateTime asOf = upTo ?? DateTime.now();
    final DateTime trackStart = firstOfMonth(settings.trackingStart);
    final DateTime end = firstOfMonth(asOf);
    final MonthlyMap income = <DateTime, double>{
      for (final DateTime m in monthsBetween(trackStart, end)) m: 0.0,
    };

    for (final Trip trip in trips) {
      // Day-rate income split across the months the trip covers (in USD).
      for (final DateTime month in income.keys) {
        final int days = trip.workingDaysInMonth(month, asOf: asOf);
        if (days > 0) {
          income[month] = income[month]! +
              CurrencyRates.toUsd(days * trip.dayRate, trip.currency);
        }
      }
      // Allowance: attributed to the trip's start month, clamped to tracking.
      if (trip.totalAllowance != 0) {
        DateTime attrib = firstOfMonth(trip.startMonth);
        if (attrib.isBefore(trackStart)) attrib = trackStart;
        if (income.containsKey(attrib)) {
          income[attrib] = income[attrib]! +
              CurrencyRates.toUsd(trip.totalAllowance, trip.currency);
        }
      }
    }
    return income;
  }

  /// Set of first-of-month dates that already have a credited salary.
  static Set<DateTime> creditedMonths(List<FinanceTransaction> txns) {
    return txns
        .where((FinanceTransaction t) =>
            t.type == TransactionType.incomeCredit && t.period != null)
        .map((FinanceTransaction t) => firstOfMonth(t.period!))
        .toSet();
  }

  static FinanceSummary summarize({
    required List<Trip> trips,
    required List<FinanceTransaction> transactions,
    required AppSettings settings,
    DateTime? now,
  }) {
    final DateTime today = now ?? DateTime.now();
    final DateTime thisMonth = firstOfMonth(today);
    final DateTime prevMonth = addMonths(thisMonth, -1);

    final MonthlyMap income = monthlyIncome(trips, settings, upTo: today);

    final double thisMonthEarnings = income[thisMonth] ?? 0;
    final double prevMonthEarnings = income[prevMonth] ?? 0;

    final double totalAccumulatedIncome =
        income.values.fold<double>(0.0, (double s, double v) => s + v);

    // Income is banked automatically when a trip completes (an income_credit
    // transaction linked to the trip).
    final double totalIncomeReceived = transactions
        .where((FinanceTransaction t) => t.type == TransactionType.incomeCredit)
        .fold<double>(0.0, (double s, FinanceTransaction t) => s + t.amount.abs());

    // Pending = earned so far (e.g. an ongoing trip) but not yet banked.
    final double pending =
        (totalAccumulatedIncome - totalIncomeReceived).clamp(0, double.infinity);
    const List<DateTime> due = <DateTime>[];
    // Previous month "paid" = trip income banked with an end date last month.
    final double previousMonthPaid = transactions
        .where((FinanceTransaction t) =>
            t.type == TransactionType.incomeCredit &&
            firstOfMonth(t.date) == prevMonth)
        .fold<double>(0.0, (double s, FinanceTransaction t) => s + t.amount.abs());

    final double totalExpenses = transactions
        .where((FinanceTransaction t) =>
            t.type == TransactionType.expense ||
            t.type == TransactionType.withdrawal)
        .fold<double>(0.0, (double s, FinanceTransaction t) => s + t.amount.abs());

    final double initialUsd = CurrencyRates.toUsd(
        settings.initialBalance, settings.initialBalanceCurrency);
    final double balance = initialUsd +
        transactions.fold<double>(
            0.0, (double s, FinanceTransaction t) => s + t.signedAmount);

    final int activeTrips = trips.where((Trip t) => t.isOngoing).length;

    return FinanceSummary(
      currentBalance: balance,
      thisMonthEarnings: thisMonthEarnings,
      previousMonthEarnings: prevMonthEarnings,
      previousMonthPaid: previousMonthPaid,
      totalExpenses: totalExpenses,
      netProfit: totalAccumulatedIncome - totalExpenses,
      pendingIncome: pending,
      totalAccumulatedIncome: totalAccumulatedIncome,
      totalIncomeReceived: totalIncomeReceived,
      activeTrips: activeTrips,
      monthlyIncome: income,
      dueMonths: due,
      baseCurrency: settings.baseCurrency,
    );
  }

  /// Expenses (expense + withdrawal) per month, keyed by first-of-month.
  static MonthlyMap expensesByMonth(List<FinanceTransaction> txns) {
    final MonthlyMap out = <DateTime, double>{};
    for (final FinanceTransaction t in txns) {
      if (t.type == TransactionType.expense ||
          t.type == TransactionType.withdrawal) {
        final DateTime m = firstOfMonth(t.date);
        out[m] = (out[m] ?? 0) + t.amount.abs();
      }
    }
    return out;
  }

  /// Expense totals by category for [month] (donut chart data).
  static Map<String, double> expenseBreakdown(
    List<FinanceTransaction> txns,
    DateTime month,
  ) {
    final DateTime m = firstOfMonth(month);
    final Map<String, double> out = <String, double>{};
    for (final FinanceTransaction t in txns) {
      final bool isSpend = t.type == TransactionType.expense ||
          t.type == TransactionType.withdrawal;
      if (isSpend && firstOfMonth(t.date) == m) {
        out[t.category] = (out[t.category] ?? 0) + t.amount.abs();
      }
    }
    return out;
  }

  /// Running end-of-day balance for the last [days] days (line chart data).
  static List<MapEntry<DateTime, double>> balanceSeries(
    List<FinanceTransaction> txns,
    AppSettings settings, {
    int days = 90,
    DateTime? now,
  }) {
    final DateTime today = _dateOnly(now ?? DateTime.now());
    final DateTime start = today.subtract(Duration(days: days - 1));

    // Opening balance = initial (converted to USD) + everything before window.
    double running = CurrencyRates.toUsd(
            settings.initialBalance, settings.initialBalanceCurrency) +
        txns
            .where((FinanceTransaction t) => _dateOnly(t.date).isBefore(start))
            .fold<double>(0.0, (double s, FinanceTransaction t) => s + t.signedAmount);

    final List<MapEntry<DateTime, double>> series =
        <MapEntry<DateTime, double>>[];
    for (int i = 0; i < days; i++) {
      final DateTime day = start.add(Duration(days: i));
      running += txns
          .where((FinanceTransaction t) => _dateOnly(t.date) == day)
          .fold<double>(0.0, (double s, FinanceTransaction t) => s + t.signedAmount);
      series.add(MapEntry<DateTime, double>(day, running));
    }
    return series;
  }

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
}
