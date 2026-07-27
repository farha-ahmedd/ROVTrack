import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/finance_transaction.dart';
import '../models/trip.dart';
import '../repositories/settings_repository.dart';
import '../repositories/transaction_repository.dart';
import '../services/supabase_service.dart';
import '../utils/income_calculator.dart';
import 'view_status.dart';

/// Owns finance state: settings, transactions, and the trips it reads (pushed
/// in from [TripProvider]). Exposes the derived [FinanceSummary] and chart data.
class FinanceProvider extends ChangeNotifier {
  FinanceProvider({
    SettingsRepository? settingsRepository,
    TransactionRepository? transactionRepository,
  })  : _settingsRepo = settingsRepository ?? SettingsRepository(),
        _txnRepo = transactionRepository ?? TransactionRepository();

  final SettingsRepository _settingsRepo;
  final TransactionRepository _txnRepo;

  ViewStatus _status = ViewStatus.initial;
  String? _errorMessage;
  AppSettings? _settings;
  List<FinanceTransaction> _transactions = <FinanceTransaction>[];
  List<Trip> _trips = <Trip>[];

  ViewStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get needsSetup => _status == ViewStatus.ready && _settings == null;
  AppSettings get settings => _settings ?? AppSettings.defaults();
  List<FinanceTransaction> get transactions =>
      List<FinanceTransaction>.unmodifiable(_transactions);
  List<Trip> get trips => List<Trip>.unmodifiable(_trips);

  /// The full derived snapshot used across the dashboard.
  FinanceSummary get summary => FinanceCalculator.summarize(
        trips: _trips,
        transactions: _transactions,
        settings: settings,
      );

  // --- Chart data helpers -------------------------------------------------

  MonthlyMap incomeByMonth() =>
      FinanceCalculator.monthlyIncome(_trips, settings);

  MonthlyMap expensesByMonth() =>
      FinanceCalculator.expensesByMonth(_transactions);

  Map<String, double> expenseBreakdownThisMonth() =>
      FinanceCalculator.expenseBreakdown(_transactions, DateTime.now());

  List<MapEntry<DateTime, double>> balanceSeries({int days = 90}) =>
      FinanceCalculator.balanceSeries(_transactions, settings, days: days);

  /// Recent transactions, newest first.
  List<FinanceTransaction> recent({int limit = 10}) {
    final List<FinanceTransaction> sorted =
        List<FinanceTransaction>.from(_transactions)
          ..sort((FinanceTransaction a, FinanceTransaction b) =>
              b.date.compareTo(a.date));
    return sorted.take(limit).toList();
  }

  // --- Loading ------------------------------------------------------------

  Future<void> load() async {
    _status = ViewStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final List<Object> results = await Future.wait<Object>(<Future<Object>>[
        _settingsRepo.fetch().then((AppSettings? s) => s ?? const _NoSettings()),
        _txnRepo.fetchAll(),
      ]);
      final Object settingsResult = results[0];
      _settings = settingsResult is AppSettings ? settingsResult : null;
      _transactions = results[1] as List<FinanceTransaction>;
      _status = ViewStatus.ready;
    } on DataException catch (e) {
      _errorMessage = e.message;
      _status = ViewStatus.error;
    }
    notifyListeners();
  }

  void reset() {
    _settings = null;
    _transactions = <FinanceTransaction>[];
    _trips = <Trip>[];
    _status = ViewStatus.initial;
    _errorMessage = null;
    notifyListeners();
  }

  /// Called by the proxy provider whenever the trip list changes.
  void updateTrips(List<Trip> trips) {
    _trips = trips;
    notifyListeners();
  }

  // --- Mutations ----------------------------------------------------------

  Future<void> saveSettings(AppSettings settings) async {
    _settings = await _settingsRepo.save(settings);
    notifyListeners();
  }

  Future<void> addTransaction(FinanceTransaction txn) async {
    final FinanceTransaction created = await _txnRepo.create(txn);
    _transactions = <FinanceTransaction>[..._transactions, created];
    notifyListeners();
  }

  Future<void> updateTransaction(FinanceTransaction txn) async {
    final FinanceTransaction updated = await _txnRepo.update(txn);
    _transactions = _transactions
        .map((FinanceTransaction t) => t.id == updated.id ? updated : t)
        .toList();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    await _txnRepo.delete(id);
    _transactions =
        _transactions.where((FinanceTransaction t) => t.id != id).toList();
    notifyListeners();
  }

  // --- Auto-banking of completed trips ------------------------------------

  static const String kTripIncomeCategory = 'Trip income';

  FinanceTransaction? _linkedIncome(String tripId) {
    for (final FinanceTransaction t in _transactions) {
      if (t.type == TransactionType.incomeCredit && t.linkedTripId == tripId) {
        return t;
      }
    }
    return null;
  }

  /// Keeps a trip's banked income in sync: a completed trip has exactly one
  /// income entry equal to its income; an ongoing trip has none.
  Future<void> onTripSaved(Trip trip) async {
    final FinanceTransaction? existing = _linkedIncome(trip.id);
    // Income is banked only once a trip is completed (future/ongoing don't bank).
    if (trip.status != TripStatus.completed) {
      if (existing != null) await deleteTransaction(existing.id);
      return;
    }
    final double amount = trip.incomeUsd; // stored canonically in USD
    final DateTime date = trip.endDate ?? DateTime.now();
    if (existing == null) {
      await addTransaction(FinanceTransaction(
        id: '',
        amount: amount,
        type: TransactionType.incomeCredit,
        category: kTripIncomeCategory,
        date: date,
        linkedTripId: trip.id,
        description: trip.vessel,
      ));
    } else if ((existing.amount - amount).abs() > 0.001 ||
        existing.date != date) {
      await updateTransaction(existing.copyWith(amount: amount, date: date));
    }
  }

  /// Removes the banked income for a deleted trip.
  Future<void> onTripDeleted(String tripId) async {
    final FinanceTransaction? existing = _linkedIncome(tripId);
    if (existing != null) await deleteTransaction(existing.id);
  }

  /// One-shot reconciliation on load: ensure every completed trip is banked and
  /// drop income entries whose trip no longer exists.
  Future<void> reconcileTripIncome(List<Trip> trips) async {
    for (final Trip t in trips) {
      await onTripSaved(t);
    }
    final Set<String> ids = trips.map((Trip t) => t.id).toSet();
    final List<FinanceTransaction> orphans = _transactions
        .where((FinanceTransaction t) =>
            t.type == TransactionType.incomeCredit &&
            t.linkedTripId != null &&
            !ids.contains(t.linkedTripId))
        .toList();
    for (final FinanceTransaction t in orphans) {
      await deleteTransaction(t.id);
    }
  }
}

/// Sentinel used to distinguish "no settings row" from a fetch error in
/// [Future.wait], since the list is homogeneous.
class _NoSettings {
  const _NoSettings();
}
