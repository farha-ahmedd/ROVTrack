import 'package:flutter/foundation.dart';

/// A single named allowance on a trip (e.g. "Mobilisation", "Travel").
@immutable
class Allowance {
  const Allowance({required this.label, required this.amount});

  final String label;
  final double amount;

  factory Allowance.fromMap(Map<String, dynamic> map) => Allowance(
        label: (map['label'] as String?)?.trim().isNotEmpty == true
            ? (map['label'] as String).trim()
            : 'Allowance',
        amount: (map['amount'] as num?)?.toDouble() ?? 0,
      );

  Map<String, dynamic> toMap() =>
      <String, dynamic>{'label': label, 'amount': amount};

  Allowance copyWith({String? label, double? amount}) =>
      Allowance(label: label ?? this.label, amount: amount ?? this.amount);
}
