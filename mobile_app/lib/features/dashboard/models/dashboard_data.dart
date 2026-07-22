class DashboardData {
  final String currencySymbol;
  final DashboardKpis kpis;
  final DashboardCharts charts;
  final List<RecentTransaction> recentTransactions;
  final List<ActiveTrip> activeTrips;
  final SalaryAlert? salaryAlert;

  DashboardData({
    required this.currencySymbol,
    required this.kpis,
    required this.charts,
    required this.recentTransactions,
    required this.activeTrips,
    this.salaryAlert,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      currencySymbol: json['currency_symbol'] ?? '\$',
      kpis: DashboardKpis.fromJson(json['kpis'] ?? {}),
      charts: DashboardCharts.fromJson(json['charts'] ?? {}),
      recentTransactions: (json['recentTransactions'] as List? ?? [])
          .map((e) => RecentTransaction.fromJson(e))
          .toList(),
      activeTrips: (json['activeTrips'] as List? ?? [])
          .map((e) => ActiveTrip.fromJson(e))
          .toList(),
      salaryAlert: json['salaryAlert'] != null
          ? SalaryAlert.fromJson(json['salaryAlert'])
          : null,
    );
  }
}

class DashboardKpis {
  final double currentBalance;
  final double thisMonthEarnings;
  final double previousMonthPaid;
  final double totalExpenses;
  final double netProfit;
  final double pendingIncome;
  final double totalAccumulatedIncome;
  final int activeTrips;

  DashboardKpis({
    required this.currentBalance,
    required this.thisMonthEarnings,
    required this.previousMonthPaid,
    required this.totalExpenses,
    required this.netProfit,
    required this.pendingIncome,
    required this.totalAccumulatedIncome,
    required this.activeTrips,
  });

  factory DashboardKpis.fromJson(Map<String, dynamic> json) {
    return DashboardKpis(
      currentBalance: (json['current_balance'] ?? 0).toDouble(),
      thisMonthEarnings: (json['this_month_earnings'] ?? 0).toDouble(),
      previousMonthPaid: (json['previous_month_paid'] ?? 0).toDouble(),
      totalExpenses: (json['total_expenses'] ?? 0).toDouble(),
      netProfit: (json['net_profit'] ?? 0).toDouble(),
      pendingIncome: (json['pending_income'] ?? 0).toDouble(),
      totalAccumulatedIncome: (json['total_accumulated_income'] ?? 0).toDouble(),
      activeTrips: (json['active_trips'] ?? 0).toInt(),
    );
  }
}

class DashboardCharts {
  final List<IncomeExpenseEntry> incomeExpense;
  final List<BalanceTrendEntry> balanceTrend;
  final List<ExpenseBreakdownEntry> expenseBreakdown;

  DashboardCharts({
    required this.incomeExpense,
    required this.balanceTrend,
    required this.expenseBreakdown,
  });

  factory DashboardCharts.fromJson(Map<String, dynamic> json) {
    return DashboardCharts(
      incomeExpense: (json['incomeExpense'] as List? ?? [])
          .map((e) => IncomeExpenseEntry.fromJson(e))
          .toList(),
      balanceTrend: (json['balanceTrend'] as List? ?? [])
          .map((e) => BalanceTrendEntry.fromJson(e))
          .toList(),
      expenseBreakdown: (json['expenseBreakdown'] as List? ?? [])
          .map((e) => ExpenseBreakdownEntry.fromJson(e))
          .toList(),
    );
  }
}

class IncomeExpenseEntry {
  final String month;
  final double income;
  final double expenses;

  IncomeExpenseEntry({
    required this.month,
    required this.income,
    required this.expenses,
  });

  factory IncomeExpenseEntry.fromJson(Map<String, dynamic> json) {
    return IncomeExpenseEntry(
      month: json['month'] ?? '',
      income: (json['income'] ?? 0).toDouble(),
      expenses: (json['expenses'] ?? 0).toDouble(),
    );
  }
}

class BalanceTrendEntry {
  final String date;
  final double balance;

  BalanceTrendEntry({required this.date, required this.balance});

  factory BalanceTrendEntry.fromJson(Map<String, dynamic> json) {
    return BalanceTrendEntry(
      date: json['date'] ?? '',
      balance: (json['balance'] ?? 0).toDouble(),
    );
  }
}

class ExpenseBreakdownEntry {
  final String category;
  final double amount;

  ExpenseBreakdownEntry({required this.category, required this.amount});

  factory ExpenseBreakdownEntry.fromJson(Map<String, dynamic> json) {
    return ExpenseBreakdownEntry(
      category: json['category'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
    );
  }
}

class RecentTransaction {
  final int id;
  final double amount;
  final String type;
  final String category;
  final String? description;
  final String date;

  RecentTransaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.category,
    this.description,
    required this.date,
  });

  factory RecentTransaction.fromJson(Map<String, dynamic> json) {
    return RecentTransaction(
      id: json['id'] ?? 0,
      amount: (json['amount'] ?? 0).toDouble(),
      type: json['type'] ?? '',
      category: json['category'] ?? '',
      description: json['description'],
      date: json['date'] ?? '',
    );
  }
}

class ActiveTrip {
  final int id;
  final String title;
  final String startDate;
  final double dailyRate;
  final int daysElapsed;
  final double earned;

  ActiveTrip({
    required this.id,
    required this.title,
    required this.startDate,
    required this.dailyRate,
    required this.daysElapsed,
    required this.earned,
  });

  factory ActiveTrip.fromJson(Map<String, dynamic> json) {
    return ActiveTrip(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      startDate: json['start_date'] ?? '',
      dailyRate: (json['daily_rate'] ?? 0).toDouble(),
      daysElapsed: json['days_elapsed'] ?? 0,
      earned: (json['earned'] ?? 0).toDouble(),
    );
  }
}

class SalaryAlert {
  final int year;
  final int month;
  final String monthName;
  final double amount;

  SalaryAlert({
    required this.year,
    required this.month,
    required this.monthName,
    required this.amount,
  });

  factory SalaryAlert.fromJson(Map<String, dynamic> json) {
    return SalaryAlert(
      year: json['year'] ?? 0,
      month: json['month'] ?? 0,
      monthName: json['month_name'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
    );
  }
}
