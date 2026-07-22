class AppConstants {
  AppConstants._();

  static const String appName = 'ROVTrack';
  static const String tokenKey = 'auth_token';

  static const List<String> transactionTypes = [
    'expense',
    'withdrawal',
    'income_credit',
    'adjustment',
  ];

  static const Map<String, String> typeLabels = {
    'expense': 'Expense',
    'withdrawal': 'Withdrawal',
    'income_credit': 'Income Credit',
    'adjustment': 'Adjustment',
  };
}
