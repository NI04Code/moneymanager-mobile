import 'package:decimal/decimal.dart';

/// Deterministic currency metadata specifying minor-unit scale per ISO 4217 code.
///
/// Using an explicit registry ensures cash amounts stored as 64-bit SQLite
/// INTEGER minor units convert deterministically to/from [Decimal] without any
/// floating-point arithmetic.
final class CurrencySpec {
  const CurrencySpec({
    required this.code,
    required this.symbol,
    required this.minorDigits,
  });

  final String code;
  final String symbol;
  final int minorDigits;

  BigInt get scaleFactor => BigInt.from(10).pow(minorDigits);
  Decimal get decimalScaleFactor => Decimal.fromBigInt(scaleFactor);

  /// Frequently used ISO 4217 display currencies supported by Frankfurter FX.
  static const List<String> commonDisplayCurrencies = [
    'IDR',
    'USD',
    'SGD',
    'EUR',
    'GBP',
    'JPY',
    'AUD',
    'MYR',
    'THB',
    'CNY',
    'HKD',
    'KRW',
    'CAD',
    'CHF',
    'INR',
    'PHP',
  ];

  static const Map<String, CurrencySpec> _known = {
    'IDR': CurrencySpec(code: 'IDR', symbol: 'Rp', minorDigits: 0),
    'JPY': CurrencySpec(code: 'JPY', symbol: '¥', minorDigits: 0),
    'KRW': CurrencySpec(code: 'KRW', symbol: '₩', minorDigits: 0),
    'VND': CurrencySpec(code: 'VND', symbol: '₫', minorDigits: 0),
    'USD': CurrencySpec(code: 'USD', symbol: r'$', minorDigits: 2),
    'SGD': CurrencySpec(code: 'SGD', symbol: r'S$', minorDigits: 2),
    'EUR': CurrencySpec(code: 'EUR', symbol: '€', minorDigits: 2),
    'GBP': CurrencySpec(code: 'GBP', symbol: '£', minorDigits: 2),
    'AUD': CurrencySpec(code: 'AUD', symbol: r'A$', minorDigits: 2),
    'MYR': CurrencySpec(code: 'MYR', symbol: 'RM', minorDigits: 2),
    'HKD': CurrencySpec(code: 'HKD', symbol: r'HK$', minorDigits: 2),
    'CNY': CurrencySpec(code: 'CNY', symbol: '¥', minorDigits: 2),
    'CHF': CurrencySpec(code: 'CHF', symbol: 'CHF', minorDigits: 2),
    'THB': CurrencySpec(code: 'THB', symbol: '฿', minorDigits: 2),
    'CAD': CurrencySpec(code: 'CAD', symbol: r'C$', minorDigits: 2),
    'INR': CurrencySpec(code: 'INR', symbol: '₹', minorDigits: 2),
    'PHP': CurrencySpec(code: 'PHP', symbol: '₱', minorDigits: 2),
    'BHD': CurrencySpec(code: 'BHD', symbol: 'BD', minorDigits: 3),
    'KWD': CurrencySpec(code: 'KWD', symbol: 'KD', minorDigits: 3),
  };

  static CurrencySpec of(String currencyCode) {
    final normalized = currencyCode.trim().toUpperCase();
    return _known[normalized] ??
        CurrencySpec(code: normalized, symbol: normalized, minorDigits: 2);
  }
}
