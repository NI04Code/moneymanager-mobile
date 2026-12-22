import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';

/// Investable instruments (stocks, ETFs, crypto, Indonesian mutual funds,
/// bonds, commodities) with locally cached latest price and source metadata.
@DataClassName('AssetRow')
class Assets extends Table {
  @override
  String get tableName => 'assets';

  TextColumn get id => text()();
  TextColumn get ticker => text().withLength(min: 1, max: 32)();
  TextColumn get name => text().withLength(min: 1, max: 120)();

  /// One of: 'stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'other'.
  TextColumn get assetClass => text()();

  /// Quote currency of [lastPrice] (e.g., 'IDR', 'USD').
  TextColumn get currency => text().withLength(min: 3, max: 6)();

  /// One of: 'yahoo', 'finnhub', 'twelve_data', 'eodhd', 'coingecko', 'manual'.
  TextColumn get priceSource => text()();

  /// Provider-specific identifier (e.g., CoinGecko id `'bitcoin'`, Yahoo symbol `'BBCA.JK'`).
  TextColumn get externalId => text().nullable()();

  /// Latest cached unit price stored as exact Decimal TEXT.
  TextColumn get lastPrice => text()
      .map(const DecimalTextConverter())
      .withDefault(Constant(Decimal.zero.toString()))();

  /// Epoch millis when [lastPrice] was last updated (null if never priced).
  IntColumn get lastPriceAt =>
      integer().nullable().map(const EpochMillisConverter())();

  /// When true, automatic background sync skips overwriting this asset's price.
  BoolColumn get isManualOverride =>
      boolean().withDefault(const Constant(false))();

  /// Optional unit label override (e.g., `'g'`, `'oz'`, `'UP'`).
  TextColumn get unitLabel => text().nullable()();

  /// Optional annual interest rate in basis points (e.g., `450` = `4.50% p.a.`).
  IntColumn get interestRateBps => integer().nullable()();

  /// Optional maturity date (UTC epoch millis) for fixed-term instruments.
  IntColumn get maturityDate =>
      integer().nullable().map(const EpochMillisConverter())();

  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'UNIQUE (ticker)',
        "CHECK (asset_class IN ('stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'deposito', 'other'))",
        "CHECK (price_source IN ('yahoo', 'finnhub', 'twelve_data', 'eodhd', 'coingecko', 'manual'))",
        'CHECK (length(trim(currency)) >= 3)',
      ];
}
