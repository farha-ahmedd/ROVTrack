class ReportData {
  final String currency;
  final String currencySymbol;
  final String generatedAt;
  final ReportSummary summary;
  final List<ReportTrip> trips;
  final List<ReportMonthly> monthly;
  final List<ReportTransaction> transactions;
  final List<ReportExpenseBreakdown> expenseBreakdown;

  ReportData({
    required this.currency,
    required this.currencySymbol,
    required this.generatedAt,
    required this.summary,
    required this.trips,
    required this.monthly,
    required this.transactions,
    required this.expenseBreakdown,
  });

  factory ReportData.fromJson(Map<String, dynamic> json) {
    return ReportData(
      currency: json['currency'] ?? 'USD',
      currencySymbol: json['currency_symbol'] ?? '\$',
      generatedAt: json['generated_at'] ?? '',
      summary: ReportSummary.fromJson(json['summary'] ?? {}),
      trips: (json['trips'] as List? ?? [])
          .map((e) => ReportTrip.fromJson(e))
          .toList(),
      monthly: (json['monthly'] as List? ?? [])
          .map((e) => ReportMonthly.fromJson(e))
          .toList(),
      transactions: (json['transactions'] as List? ?? [])
          .map((e) => ReportTransaction.fromJson(e))
          .toList(),
      expenseBreakdown: (json['expenseBreakdown'] as List? ?? [])
          .map((e) => ReportExpenseBreakdown.fromJson(e))
          .toList(),
    );
  }
}

class ReportSummary {
  final double currentBalance;
  final double totalAccumulatedIncome;
  final double totalExpenses;
  final double netProfit;
  final int tripCount;

  ReportSummary({
    required this.currentBalance,
    required this.totalAccumulatedIncome,
    required this.totalExpenses,
    required this.netProfit,
    required this.tripCount,
  });

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    return ReportSummary(
      currentBalance: (json['current_balance'] ?? 0).toDouble(),
      totalAccumulatedIncome: (json['total_accumulated_income'] ?? 0).toDouble(),
      totalExpenses: (json['total_expenses'] ?? 0).toDouble(),
      netProfit: (json['net_profit'] ?? 0).toDouble(),
      tripCount: json['trip_count'] ?? 0,
    );
  }
}

class ReportTrip {
  final String title;
  final String startDate;
  final String? endDate;
  final String status;
  final double dailyRate;
  final double allowance;
  final int workingDays;
  final double total;

  ReportTrip({
    required this.title,
    required this.startDate,
    this.endDate,
    required this.status,
    required this.dailyRate,
    required this.allowance,
    required this.workingDays,
    required this.total,
  });

  factory ReportTrip.fromJson(Map<String, dynamic> json) {
    return ReportTrip(
      title: json['title'] ?? '',
      startDate: json['start_date'] ?? '',
      endDate: json['end_date'],
      status: json['status'] ?? '',
      dailyRate: (json['daily_rate'] ?? 0).toDouble(),
      allowance: (json['allowance'] ?? 0).toDouble(),
      workingDays: json['working_days'] ?? 0,
      total: (json['total'] ?? 0).toDouble(),
    );
  }
}

class ReportMonthly {
  final int year;
  final int month;
  final String monthName;
  final int totalWorkingDays;
  final double incomeFromTrips;
  final double allowances;
  final double totalIncome;
  final bool isCredited;

  ReportMonthly({
    required this.year,
    required this.month,
    required this.monthName,
    required this.totalWorkingDays,
    required this.incomeFromTrips,
    required this.allowances,
    required this.totalIncome,
    required this.isCredited,
  });

  factory ReportMonthly.fromJson(Map<String, dynamic> json) {
    return ReportMonthly(
      year: json['year'] ?? 0,
      month: json['month'] ?? 0,
      monthName: json['month_name'] ?? '',
      totalWorkingDays: json['total_working_days'] ?? 0,
      incomeFromTrips: (json['income_from_trips'] ?? 0).toDouble(),
      allowances: (json['allowances'] ?? 0).toDouble(),
      totalIncome: (json['total_income'] ?? 0).toDouble(),
      isCredited: json['is_credited'] ?? false,
    );
  }
}

class ReportTransaction {
  final String date;
  final String type;
  final String category;
  final String? description;
  final double amount;

  ReportTransaction({
    required this.date,
    required this.type,
    required this.category,
    this.description,
    required this.amount,
  });

  factory ReportTransaction.fromJson(Map<String, dynamic> json) {
    return ReportTransaction(
      date: json['date'] ?? '',
      type: json['type'] ?? '',
      category: json['category'] ?? '',
      description: json['description'],
      amount: (json['amount'] ?? 0).toDouble(),
    );
  }
}

class ReportExpenseBreakdown {
  final String category;
  final double amount;

  ReportExpenseBreakdown({required this.category, required this.amount});

  factory ReportExpenseBreakdown.fromJson(Map<String, dynamic> json) {
    return ReportExpenseBreakdown(
      category: json['category'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
    );
  }
}
