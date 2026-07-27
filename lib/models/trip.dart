import 'package:flutter/material.dart';

import '../utils/currency_rates.dart';
import 'allowance.dart';

/// Lifecycle status of a trip relative to today.
enum TripStatus { future, ongoing, completed }

/// A single offshore trip / rotation.
///
/// Income for a trip is [dayRate] multiplied by the number of inclusive days
/// between [startDate] and [endDate] (or today, if the trip is ongoing), plus
/// the sum of its [allowances].
@immutable
class Trip {
  const Trip({
    required this.id,
    required this.vessel,
    required this.startDate,
    required this.dayRate,
    required this.currency,
    this.allowances = const <Allowance>[],
    this.client,
    this.system,
    this.role,
    this.endDate,
    this.notes,
    this.createdAt,
  });

  final String id;
  final String vessel;
  final String? role;

  /// Client company for the trip.
  final String? client;

  /// ROV / equipment system used on the trip.
  final String? system;
  final DateTime startDate;

  /// `null` means the trip is still ongoing.
  final DateTime? endDate;
  final double dayRate;
  final String currency;

  /// Named one-off allowances, all attributed to the trip's start month.
  final List<Allowance> allowances;
  final String? notes;
  final DateTime? createdAt;

  /// Lifecycle status relative to [asOf] (defaults to today):
  /// future (not started), ongoing (started, not finished), completed.
  TripStatus statusAsOf([DateTime? asOf]) {
    final DateTime today = DateUtils.dateOnly(asOf ?? DateTime.now());
    final DateTime start = DateUtils.dateOnly(startDate);
    if (start.isAfter(today)) return TripStatus.future;
    if (endDate == null) return TripStatus.ongoing;
    final DateTime end = DateUtils.dateOnly(endDate!);
    return end.isBefore(today) ? TripStatus.completed : TripStatus.ongoing;
  }

  TripStatus get status => statusAsOf();
  bool get isOngoing => status == TripStatus.ongoing;
  bool get isFuture => status == TripStatus.future;
  bool get isCompleted => status == TripStatus.completed;

  /// Sum of all allowance amounts.
  double get totalAllowance =>
      allowances.fold<double>(0, (double s, Allowance a) => s + a.amount);

  /// Inclusive number of days offshore so far (never negative for future trips).
  int get days {
    final DateTime end = endDate ?? DateTime.now();
    final DateTime from = DateUtils.dateOnly(startDate);
    final DateTime to = DateUtils.dateOnly(end);
    final int d = to.difference(from).inDays + 1;
    return d < 0 ? 0 : d;
  }

  /// Total income earned on this trip, in the trip's own [currency].
  double get income => days * dayRate + totalAllowance;

  /// Trip income converted to USD (the app's canonical currency).
  double get incomeUsd => CurrencyRates.toUsd(income, currency);

  factory Trip.fromMap(Map<String, dynamic> map) {
    // Allowances come from the `allowances` JSONB list; fall back to the legacy
    // single `allowance` numeric column for older rows.
    List<Allowance> allowances = <Allowance>[];
    final Object? raw = map['allowances'];
    if (raw is List) {
      allowances = raw
          .whereType<Map<String, dynamic>>()
          .map(Allowance.fromMap)
          .toList();
    }
    if (allowances.isEmpty) {
      final double legacy = (map['allowance'] as num?)?.toDouble() ?? 0;
      if (legacy != 0) {
        allowances = <Allowance>[Allowance(label: 'Allowance', amount: legacy)];
      }
    }

    return Trip(
      id: map['id'] as String,
      vessel: (map['vessel'] as String?) ?? '',
      role: map['role'] as String?,
      client: map['client'] as String?,
      system: map['system'] as String?,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: map['end_date'] == null
          ? null
          : DateTime.parse(map['end_date'] as String),
      dayRate: (map['day_rate'] as num?)?.toDouble() ?? 0,
      currency: (map['currency'] as String?) ?? 'USD',
      allowances: allowances,
      notes: map['notes'] as String?,
      createdAt: map['created_at'] == null
          ? null
          : DateTime.parse(map['created_at'] as String),
    );
  }

  /// Fields written to Supabase. `id`/`user_id`/`created_at` are managed by the
  /// database, so they are intentionally excluded.
  Map<String, dynamic> toInsert() {
    return <String, dynamic>{
      'vessel': vessel,
      'role': role,
      'client': client,
      'system': system,
      'start_date': _dateOnly(startDate),
      'end_date': endDate == null ? null : _dateOnly(endDate!),
      'day_rate': dayRate,
      'currency': currency,
      'allowances':
          allowances.map((Allowance a) => a.toMap()).toList(growable: false),
      // Keep the legacy column in sync (total) for backward compatibility.
      'allowance': totalAllowance,
      'notes': notes,
    };
  }

  Trip copyWith({
    String? vessel,
    String? role,
    String? client,
    String? system,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    double? dayRate,
    String? currency,
    List<Allowance>? allowances,
    String? notes,
  }) {
    return Trip(
      id: id,
      vessel: vessel ?? this.vessel,
      role: role ?? this.role,
      client: client ?? this.client,
      system: system ?? this.system,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      dayRate: dayRate ?? this.dayRate,
      currency: currency ?? this.currency,
      allowances: allowances ?? this.allowances,
      notes: notes ?? this.notes,
      createdAt: createdAt,
    );
  }

  /// Inclusive working days of this trip that fall within the calendar month
  /// starting at [monthStart] (which must be the first day of a month).
  /// [asOf] is the reference "today" for ongoing trips (defaults to now).
  int workingDaysInMonth(DateTime monthStart, {DateTime? asOf}) {
    final DateTime monthEnd =
        DateTime(monthStart.year, monthStart.month + 1, 0); // last day of month
    final DateTime tripStart = DateUtils.dateOnly(startDate);
    final DateTime tripEnd =
        DateUtils.dateOnly(endDate ?? asOf ?? DateTime.now());
    final DateTime from = tripStart.isAfter(monthStart) ? tripStart : monthStart;
    final DateTime to = tripEnd.isBefore(monthEnd) ? tripEnd : monthEnd;
    if (to.isBefore(from)) return 0;
    return to.difference(from).inDays + 1;
  }

  /// First day of the month in which this trip starts.
  DateTime get startMonth => DateTime(startDate.year, startDate.month, 1);

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
