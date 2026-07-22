class Trip {
  final int id;
  final String title;
  final String startDate;
  final String? endDate;
  final bool isOngoing;
  final double dailyRate;
  final double allowance;
  final String currency;
  final String? notes;
  final int workingDays;
  final double earned;
  final String? createdAt;
  final String? updatedAt;

  Trip({
    required this.id,
    required this.title,
    required this.startDate,
    this.endDate,
    required this.isOngoing,
    required this.dailyRate,
    required this.allowance,
    required this.currency,
    this.notes,
    required this.workingDays,
    required this.earned,
    this.createdAt,
    this.updatedAt,
  });

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json['id'] ?? 0,
      title: json['title'] ?? '',
      startDate: json['start_date'] ?? '',
      endDate: json['end_date'],
      isOngoing: json['is_ongoing'] ?? false,
      dailyRate: (json['daily_rate'] ?? 0).toDouble(),
      allowance: (json['allowance'] ?? 0).toDouble(),
      currency: json['currency'] ?? 'USD',
      notes: json['notes'],
      workingDays: json['working_days'] ?? 0,
      earned: (json['earned'] ?? 0).toDouble(),
      createdAt: json['created_at'],
      updatedAt: json['updated_at'],
    );
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'title': title,
      'start_date': startDate,
      'end_date': isOngoing ? null : endDate,
      'is_ongoing': isOngoing,
      'daily_rate': dailyRate,
      'allowance': allowance,
      'currency': currency,
      'notes': notes,
    };
  }
}
