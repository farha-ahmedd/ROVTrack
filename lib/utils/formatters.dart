import 'package:intl/intl.dart';

/// Shared, locale-aware formatting helpers.
class Formatters {
  const Formatters._();

  static final DateFormat _dayMonthYear = DateFormat('d MMM yyyy');
  static final DateFormat _monthYear = DateFormat('MMM yyyy');

  /// e.g. "7 Aug 2026".
  static String date(DateTime date) => _dayMonthYear.format(date);

  /// e.g. "Aug 2026".
  static String monthYear(DateTime date) => _monthYear.format(date);

  /// Formats a money amount with the currency code, e.g. "USD 12,500".
  static String money(double amount, String currencyCode) {
    final NumberFormat format = NumberFormat.currency(
      symbol: '$currencyCode ',
      decimalDigits: amount.truncateToDouble() == amount ? 0 : 2,
    );
    return format.format(amount).trim();
  }

  /// Human-friendly relative expiry, e.g. "in 12 days" / "3 days ago".
  static String relativeDays(int days) {
    if (days == 0) return 'today';
    if (days > 0) return 'in $days day${days == 1 ? '' : 's'}';
    final int ago = days.abs();
    return '$ago day${ago == 1 ? '' : 's'} ago';
  }
}

/// Currencies offered when logging trips. Kept short and offshore-relevant.
const List<String> kSupportedCurrencies = <String>[
  'USD',
  'GBP',
  'EUR',
  'AUD',
  'NOK',
  'CAD',
  'AED',
  'SGD',
];
