class AppSettings {
  final int id;
  final String currency;
  final String currencySymbol;
  final double initialBalance;
  final String timezone;
  final String? updatedAt;

  AppSettings({
    required this.id,
    required this.currency,
    required this.currencySymbol,
    required this.initialBalance,
    required this.timezone,
    this.updatedAt,
  });

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      id: json['id'] ?? 0,
      currency: json['currency'] ?? 'USD',
      currencySymbol: json['currency_symbol'] ?? '\$',
      initialBalance: (json['initial_balance'] ?? 0).toDouble(),
      timezone: json['timezone'] ?? 'UTC',
      updatedAt: json['updated_at'],
    );
  }
}
