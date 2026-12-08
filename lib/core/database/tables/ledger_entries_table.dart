import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/transactions_table.dart';

/// Atomic cash movement lines linking BOTH an [Accounts] container and a
/// [Categories] purpose under a parent [Transactions] header.
///
/// Signed [amountMinor] is stored in the account's native currency minor units:
/// positive = cash credit into `(account_id, category_id)`,
/// negative = cash debit from `(account_id, category_id)`.
@DataClassName('LedgerEntryRow')
class LedgerEntries extends Table {
  @override
  String get tableName => 'ledger_entries';

  TextColumn get id => text()();

  TextColumn get transactionId => text()
      .references(Transactions, #id, onDelete: KeyAction.cascade)();

  TextColumn get accountId => text()
      .references(Accounts, #id, onDelete: KeyAction.restrict)();

  /// Optional category assignment (`NULL` for account-only inflows, neutral
  /// transfers, account-level reconciliations, or uncategorized rows).
  TextColumn get categoryId => text()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.restrict)();

  /// Semantic leg role for strict double-entry validation and reporting.
  TextColumn get entryRole => text()();

  /// Signed cash delta in minor units of [currency] (non-zero).
  IntColumn get amountMinor => integer()();

  /// Must match the referenced account's native currency (enforced by trigger).
  TextColumn get currency => text().withLength(min: 3, max: 6)();

  /// Historical FX rate (`1 currency = fxRateToBase baseCurrency`) at event time.
  TextColumn get fxRateToBase =>
      text().map(const DecimalTextConverter())();

  TextColumn get memo => text().nullable()();
  IntColumn get createdAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK (entry_role IN ('inflow', 'outflow', 'transfer_out', 'transfer_in', 'reallocation_out', 'reallocation_in', 'asset_buy_cash', 'asset_buy_fee', 'asset_sell_proceeds', 'asset_sell_fee', 'dividend_yield', 'dividend_fee', 'adjustment'))",
        'CHECK (amount_minor <> 0)',
        'CHECK (length(trim(currency)) >= 3)',
      ];
}
