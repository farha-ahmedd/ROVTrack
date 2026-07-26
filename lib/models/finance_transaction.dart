import 'package:flutter/material.dart';

/// The kind of a financial transaction and how it affects the balance.
enum TransactionType { incomeCredit, expense, withdrawal, adjustment }

extension TransactionTypeX on TransactionType {
  /// Database string value.
  String get value => switch (this) {
        TransactionType.incomeCredit => 'income_credit',
        TransactionType.expense => 'expense',
        TransactionType.withdrawal => 'withdrawal',
        TransactionType.adjustment => 'adjustment',
      };

  String get label => switch (this) {
        TransactionType.incomeCredit => 'Salary credit',
        TransactionType.expense => 'Expense',
        TransactionType.withdrawal => 'Withdrawal',
        TransactionType.adjustment => 'Adjustment',
      };

  /// True when this type increases the balance.
  bool get isCredit =>
      this == TransactionType.incomeCredit || this == TransactionType.adjustment;

  static TransactionType fromValue(String v) => switch (v) {
        'income_credit' => TransactionType.incomeCredit,
        'expense' => TransactionType.expense,
        'withdrawal' => TransactionType.withdrawal,
        'adjustment' => TransactionType.adjustment,
        _ => TransactionType.expense,
      };
}

/// Predefined expense categories (users cannot add new ones in the MVP).
const List<String> kExpenseCategories = <String>[
  'Accommodation',
  'Travel',
  'Equipment',
  'Food & Meals',
  'Communication',
  'Medical',
  'Visa & Documents',
  'Insurance',
  'Tax',
  'Personal',
  'Miscellaneous',
];

@immutable
class FinanceTransaction {
  const FinanceTransaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    this.description,
    this.linkedTripId,
    this.period,
    this.createdAt,
  });

  final String id;
  final double amount;
  final TransactionType type;
  final String category;
  final String? description;
  final DateTime date;
  final String? linkedTripId;

  /// For [TransactionType.incomeCredit]: first day of the credited month.
  final DateTime? period;
  final DateTime? createdAt;

  /// Signed effect on the balance. Expenses/withdrawals always reduce it;
  /// adjustments use the entered sign.
  double get signedAmount => switch (type) {
        TransactionType.incomeCredit => amount.abs(),
        TransactionType.adjustment => amount,
        TransactionType.expense => -amount.abs(),
        TransactionType.withdrawal => -amount.abs(),
      };

  factory FinanceTransaction.fromMap(Map<String, dynamic> map) {
    return FinanceTransaction(
      id: map['id'] as String,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      type: TransactionTypeX.fromValue((map['type'] as String?) ?? 'expense'),
      category: (map['category'] as String?) ?? 'Miscellaneous',
      description: map['description'] as String?,
      date: DateTime.parse(map['date'] as String),
      linkedTripId: map['linked_trip_id'] as String?,
      period: map['period'] == null
          ? null
          : DateTime.parse(map['period'] as String),
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsert() {
    return <String, dynamic>{
      'amount': amount,
      'type': type.value,
      'category': category,
      'description': description,
      'date': _dateOnly(date),
      'linked_trip_id': linkedTripId,
      'period': period == null ? null : _dateOnly(period!),
    };
  }

  FinanceTransaction copyWith({
    double? amount,
    TransactionType? type,
    String? category,
    String? description,
    DateTime? date,
  }) {
    return FinanceTransaction(
      id: id,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      description: description ?? this.description,
      date: date ?? this.date,
      linkedTripId: linkedTripId,
      period: period,
      createdAt: createdAt,
    );
  }

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
