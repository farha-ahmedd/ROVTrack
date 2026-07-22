class MonthlyIncome {
  final int id;
  final int year;
  final int month;
  final int totalWorkingDays;
  final double incomeFromTrips;
  final double allowances;
  final double totalIncome;
  final bool isCredited;
  final String? creditedAt;

  MonthlyIncome({
    required this.id,
    required this.year,
    required this.month,
    required this.totalWorkingDays,
    required this.incomeFromTrips,
    required this.allowances,
    required this.totalIncome,
    required this.isCredited,
    this.creditedAt,
  });

  factory MonthlyIncome.fromJson(Map<String, dynamic> json) {
    return MonthlyIncome(
      id: json['id'] ?? 0,
      year: json['year'] ?? 0,
      month: json['month'] ?? 0,
      totalWorkingDays: json['total_working_days'] ?? 0,
      incomeFromTrips: (json['income_from_trips'] ?? 0).toDouble(),
      allowances: (json['allowances'] ?? 0).toDouble(),
      totalIncome: (json['total_income'] ?? 0).toDouble(),
      isCredited: json['is_credited'] ?? false,
      creditedAt: json['credited_at'],
    );
  }
}
