import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/transactions_table.dart';

/// Option A isolated asset holdings uniquely scoped to
/// `(account_id, category_id, asset_id)`.
///
/// Tracks weighted-average cost basis, cumulative realized P/L from sells, and
/// cumulative dividends without inflating deposited capital.
@DataClassName('AssetPositionRow')
class AssetLotsOrPositions extends Table {
  @override
  String get tableName => 'asset_lots_or_positions';

  TextColumn get id => text()();

  TextColumn get accountId => text()
      .references(Accounts, #id, onDelete: KeyAction.restrict)();

  TextColumn get categoryId => text()
      .references(Categories, #id, onDelete: KeyAction.restrict)();

  TextColumn get assetId => text()
      .references(Assets, #id, onDelete: KeyAction.restrict)();

  /// Fractional quantity currently held, stored as exact Decimal TEXT.
  TextColumn get unitsHeld => text()
      .map(const DecimalTextConverter())
      .withDefault(Constant(Decimal.zero.toString()))();

  /// Total remaining cost basis (including buy fees) in [currency] minor units.
  IntColumn get totalCostBasisMinor =>
      integer().withDefault(const Constant(0))();

  /// Cumulative realized P/L locked in from historical sells in [currency] minor units.
  IntColumn get realizedPlMinor =>
      integer().withDefault(const Constant(0))();

  /// Cumulative dividend/yield cash received for this position in [currency] minor units.
  IntColumn get totalDividendsMinor =>
      integer().withDefault(const Constant(0))();

  /// Must match the account's native currency (enforced by SQLite trigger).
  TextColumn get currency => text().withLength(min: 3, max: 6)();

  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'UNIQUE (account_id, category_id, asset_id)',
        'CHECK (total_cost_basis_minor >= 0)',
        'CHECK (total_dividends_minor >= 0)',
        'CHECK (length(trim(currency)) >= 3)',
      ];
}

/// Immutable per-trade audit record linked 1:1 to a parent [Transactions] row
/// for `'asset_buy'`, `'asset_sell'`, and `'dividend'` events.
@DataClassName('AssetTradeRecordRow')
class AssetTradeRecords extends Table {
  @override
  String get tableName => 'asset_trade_records';

  TextColumn get id => text()();

  TextColumn get transactionId => text()
      .references(Transactions, #id, onDelete: KeyAction.cascade)();

  TextColumn get positionId => text()
      .references(AssetLotsOrPositions, #id, onDelete: KeyAction.restrict)();

  TextColumn get accountId => text()
      .references(Accounts, #id, onDelete: KeyAction.restrict)();

  TextColumn get categoryId => text()
      .references(Categories, #id, onDelete: KeyAction.restrict)();

  TextColumn get assetId => text()
      .references(Assets, #id, onDelete: KeyAction.restrict)();

  /// One of: 'buy', 'sell', 'dividend'.
  TextColumn get tradeType => text()();

  /// Trade quantity ('0' for dividend) as exact Decimal TEXT.
  TextColumn get units => text().map(const DecimalTextConverter())();

  /// Unit execution price ('0' or per-unit yield for dividend) as exact Decimal TEXT.
  TextColumn get unitPrice => text().map(const DecimalTextConverter())();

  IntColumn get grossAmountMinor => integer()();
  IntColumn get feeMinor => integer().withDefault(const Constant(0))();

  /// Signed cash impact on `(account_id, category_id)`:
  /// buy = `-(gross + fee)`, sell = `gross - fee`, dividend = `gross - fee`.
  IntColumn get netCashImpactMinor => integer()();

  /// Signed change to `asset_lots_or_positions.total_cost_basis_minor`:
  /// buy = `+(gross + fee)`, sell = `-released_cost_basis`, dividend = `0`.
  IntColumn get costBasisDeltaMinor => integer()();

  /// Realized P/L recognized by this trade (`0` for buy/dividend).
  IntColumn get realizedPlMinor => integer().withDefault(const Constant(0))();

  IntColumn get executedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'UNIQUE (transaction_id)',
        "CHECK (trade_type IN ('buy', 'sell', 'dividend'))",
        'CHECK (gross_amount_minor >= 0)',
        'CHECK (fee_minor >= 0)',
      ];
}
