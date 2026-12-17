import 'package:decimal/decimal.dart';

enum AssetClass {
  stock('stock'),
  etf('etf'),
  crypto('crypto'),
  mutualFund('mutual_fund'),
  bond('bond'),
  commodity('commodity'),
  other('other');

  const AssetClass(this.dbValue);
  final String dbValue;

  static AssetClass fromDb(String value) {
    return AssetClass.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown AssetClass: $value'),
    );
  }
}

enum PriceSource {
  yahoo('yahoo'),
  finnhub('finnhub'),
  twelveData('twelve_data'),
  eodhd('eodhd'),
  coingecko('coingecko'),
  manual('manual');

  const PriceSource(this.dbValue);
  final String dbValue;

  static PriceSource fromDb(String value) {
    return PriceSource.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown PriceSource: $value'),
    );
  }
}

class Asset {
  const Asset({
    required this.id,
    required this.ticker,
    required this.name,
    required this.assetClass,
    required this.currency,
    required this.priceSource,
    this.externalId,
    required this.lastPrice,
    this.lastPriceAt,
    this.isManualOverride = false,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ticker;
  final String name;
  final AssetClass assetClass;
  final String currency;
  final PriceSource priceSource;
  final String? externalId;
  final Decimal lastPrice;
  final DateTime? lastPriceAt;
  final bool isManualOverride;
  final DateTime createdAt;
  final DateTime updatedAt;
}
