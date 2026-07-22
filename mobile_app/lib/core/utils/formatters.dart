import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  static String money(num? value, {String symbol = '\$'}) {
    final n = value?.toDouble() ?? 0.0;
    final sign = n < 0 ? '-' : '';
    final formatted = NumberFormat('#,##0.00', 'en_US').format(n.abs());
    return '$sign$symbol$formatted';
  }

  static String shortDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final date = DateTime.parse(iso.substring(0, 10));
      return DateFormat('dd MMM yyyy').format(date);
    } catch (_) {
      return iso;
    }
  }

  static String monthYear(int year, int month) {
    try {
      final date = DateTime(year, month);
      return DateFormat('MMMM yyyy').format(date);
    } catch (_) {
      return '$month/$year';
    }
  }

  static String monthName(int month) {
    return DateFormat('MMMM').format(DateTime(2000, month));
  }

  static String txnSign(String type) {
    switch (type) {
      case 'income_credit':
        return '+';
      case 'adjustment':
        return '±';
      default:
        return '-';
    }
  }

  static String typeLabel(String type) {
    switch (type) {
      case 'income_credit':
        return 'Income';
      case 'expense':
        return 'Expense';
      case 'withdrawal':
        return 'Withdrawal';
      case 'adjustment':
        return 'Adjustment';
      default:
        return type;
    }
  }

  static String compactNumber(num value) {
    if (value.abs() >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value.abs() >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(0);
  }
}
