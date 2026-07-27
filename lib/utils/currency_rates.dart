/// Static exchange rates used to convert between the app's canonical currency
/// (USD) and the currency the user chooses to display amounts in.
///
/// All monetary values are stored/computed in **USD**. Displays convert to the
/// selected base currency at the last moment via [fromUsd].
///
/// Rates are "units of currency per 1 USD" and are approximate/offline. They
/// can later be swapped for a live feed without touching call sites.
class CurrencyRates {
  const CurrencyRates._();

  static const Map<String, double> _perUsd = <String, double>{
    'USD': 1.0,
    'GBP': 0.79,
    'EUR': 0.92,
    'AUD': 1.52,
    'NOK': 10.7,
    'CAD': 1.37,
    'AED': 3.67,
    'SGD': 1.34,
  };

  static double _rate(String currency) => _perUsd[currency] ?? 1.0;

  /// Converts an [amount] expressed in [currency] into USD.
  static double toUsd(double amount, String currency) =>
      amount / _rate(currency);

  /// Converts a USD [amount] into [currency].
  static double fromUsd(double usd, String currency) => usd * _rate(currency);

  /// Converts [amount] from one currency to another.
  static double convert(double amount, String from, String to) =>
      fromUsd(toUsd(amount, from), to);
}
