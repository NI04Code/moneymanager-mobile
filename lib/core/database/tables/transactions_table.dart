import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';

/// Parent financial event record grouping balanced [LedgerEntries] and optional
/// [AssetTradeRecords].
@DataClassName('TransactionRow')
class Transactions extends Table {
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();

  /// One of:
  /// 'deposit', 'withdrawal', 'account_transfer', 'category_reallocation',
  /// 'asset_buy', 'asset_sell', 'dividend', 'balance_adjustment'.
  TextColumn get txType => text()();

  IntColumn get occurredAt => integer().map(const EpochMillisConverter())();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get note => text().nullable()();

  /// User base currency snapshot at transaction time (e.g., 'IDR').
  TextColumn get baseCurrency => text().withLength(min: 3, max: 6)();

  /// Primary currency of this financial event.
  TextColumn get txCurrency => text().withLength(min: 3, max: 6)();

  /// Historical FX rate (`1 txCurrency = fxRateToBase baseCurrency`) stored as
  /// exact Decimal TEXT.
  TextColumn get fxRateToBase =>
      text().map(const DecimalTextConverter())();

  TextColumn get externalRef => text().nullable()();
  IntColumn get createdAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK (tx_type IN ('deposit', 'withdrawal', 'account_transfer', 'category_reallocation', 'asset_buy', 'asset_sell', 'dividend', 'balance_adjustment'))",
        'CHECK (length(trim(base_currency)) >= 3)',
        'CHECK (length(trim(tx_currency)) >= 3)',
      ];
}
