import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';

/// Locally cached FX conversion rates (`1 baseCurrency = rate quoteCurrency`).
///
/// Always read from SQLite first for offline-first dashboard rollups; refreshed
/// asynchronously in the background via [FxProvider] (e.g., Frankfurter API).
@DataClassName('FxRateRow')
class FxRates extends Table {
  @override
  String get tableName => 'fx_rates';

  TextColumn get baseCurrency => text().withLength(min: 3, max: 6)();
  TextColumn get quoteCurrency => text().withLength(min: 3, max: 6)();

  /// Exchange multiplier stored as exact Decimal TEXT.
  TextColumn get rate => text().map(const DecimalTextConverter())();

  /// One of: 'frankfurter', 'manual'.
  TextColumn get source => text()();

  IntColumn get fetchedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {baseCurrency, quoteCurrency};

  @override
  List<String> get customConstraints => [
        "CHECK (source IN ('frankfurter', 'manual'))",
        'CHECK (length(trim(base_currency)) >= 3)',
        'CHECK (length(trim(quote_currency)) >= 3)',
      ];
}
