import 'package:decimal/decimal.dart';

enum FxRateSource {
  frankfurter('frankfurter'),
  manual('manual');

  const FxRateSource(this.dbValue);
  final String dbValue;

  static FxRateSource fromDb(String value) {
    return FxRateSource.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown FxRateSource: $value'),
    );
  }
}

class FxRate {
  const FxRate({
    required this.baseCurrency,
    required this.quoteCurrency,
    required this.rate,
    required this.source,
    required this.fetchedAt,
  });

  final String baseCurrency;
  final String quoteCurrency;
  final Decimal rate;
  final FxRateSource source;
  final DateTime fetchedAt;
}
