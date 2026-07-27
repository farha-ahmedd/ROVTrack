import 'package:flutter/material.dart';

/// Per-user financial settings: starting balance, base currency, the month
/// from which income tracking begins, and an optional profile picture.
@immutable
class AppSettings {
  const AppSettings({
    required this.initialBalance,
    required this.baseCurrency,
    required this.trackingStart,
    this.initialBalanceCurrency = 'USD',
    this.avatar,
  });

  final double initialBalance;

  /// The currency the [initialBalance] was entered in. It is shown as-is and is
  /// never re-converted to the display [baseCurrency].
  final String initialBalanceCurrency;
  final String baseCurrency;

  /// First day of the first tracked month.
  final DateTime trackingStart;

  /// Base64-encoded profile picture (small, compressed), or null.
  final String? avatar;

  factory AppSettings.defaults() => AppSettings(
        initialBalance: 0,
        baseCurrency: 'USD',
        trackingStart: DateTime(DateTime.now().year, DateTime.now().month, 1),
      );

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      initialBalance: (map['initial_balance'] as num?)?.toDouble() ?? 0,
      initialBalanceCurrency:
          (map['initial_balance_currency'] as String?) ?? 'USD',
      baseCurrency: (map['base_currency'] as String?) ?? 'USD',
      trackingStart: map['tracking_start'] == null
          ? DateTime(DateTime.now().year, DateTime.now().month, 1)
          : DateTime.parse(map['tracking_start'] as String),
      avatar: map['avatar'] as String?,
    );
  }

  Map<String, dynamic> toUpsert(String userId) {
    return <String, dynamic>{
      'user_id': userId,
      'initial_balance': initialBalance,
      'initial_balance_currency': initialBalanceCurrency,
      'base_currency': baseCurrency,
      'tracking_start':
          _dateOnly(DateTime(trackingStart.year, trackingStart.month, 1)),
      'avatar': avatar,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  AppSettings copyWith({
    double? initialBalance,
    String? initialBalanceCurrency,
    String? baseCurrency,
    DateTime? trackingStart,
    String? avatar,
    bool clearAvatar = false,
  }) {
    return AppSettings(
      initialBalance: initialBalance ?? this.initialBalance,
      initialBalanceCurrency:
          initialBalanceCurrency ?? this.initialBalanceCurrency,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      trackingStart: trackingStart ?? this.trackingStart,
      avatar: clearAvatar ? null : (avatar ?? this.avatar),
    );
  }

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
