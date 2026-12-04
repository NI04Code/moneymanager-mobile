import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';
import 'package:moneymanager_mobile/core/database/tables/tables.dart';
import 'package:moneymanager_mobile/features/accounts/data/datasources/account_dao.dart';
import 'package:moneymanager_mobile/features/categories/data/datasources/category_dao.dart';
import 'package:moneymanager_mobile/features/investments/data/datasources/investment_dao.dart';
import 'package:moneymanager_mobile/features/ledger/data/datasources/ledger_dao.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/market_cache_dao.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Assets,
    Transactions,
    LedgerEntries,
    AssetLotsOrPositions,
    AssetTradeRecords,
    FxRates,
    SplitTemplates,
    SplitTemplateItems,
    AppSettings,
  ],
  daos: [
    AccountDao,
    CategoryDao,
    InvestmentDao,
    LedgerDao,
    MarketCacheDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        // Foreign keys must be enabled per SQLite connection.
        await customStatement('PRAGMA foreign_keys = ON;');
      },
      onCreate: (m) async {
        await m.createAll();
        await _createIndexes();
        await _createIntegrityTriggers();
        await _seedDefaultSettings();
      },
    );
  }

  Future<void> _createIndexes() async {
    const indexStatements = [
      // Accounts
      'CREATE INDEX IF NOT EXISTS idx_accounts_archived_sort '
          'ON accounts (is_archived, sort_order);',

      // Categories (adjacency list + type filtering)
      'CREATE INDEX IF NOT EXISTS idx_categories_parent_id '
          'ON categories (parent_id);',
      'CREATE INDEX IF NOT EXISTS idx_categories_type_archived '
          'ON categories (category_type, is_archived, sort_order);',

      // Assets
      'CREATE INDEX IF NOT EXISTS idx_assets_source_staleness '
          'ON assets (price_source, is_manual_override, last_price_at);',

      // Transactions
      'CREATE INDEX IF NOT EXISTS idx_transactions_occurred_at '
          'ON transactions (occurred_at DESC);',
      'CREATE INDEX IF NOT EXISTS idx_transactions_type_occurred '
          'ON transactions (tx_type, occurred_at DESC);',

      // Ledger Entries (2D balance & recursive category queries)
      'CREATE INDEX IF NOT EXISTS idx_ledger_entries_tx_id '
          'ON ledger_entries (transaction_id);',
      'CREATE INDEX IF NOT EXISTS idx_ledger_entries_account_category '
          'ON ledger_entries (account_id, category_id);',
      'CREATE INDEX IF NOT EXISTS idx_ledger_entries_category_id '
          'ON ledger_entries (category_id);',
      'CREATE INDEX IF NOT EXISTS idx_ledger_entries_account_id '
          'ON ledger_entries (account_id);',

      // Option A Asset Positions & Trade Records
      'CREATE INDEX IF NOT EXISTS idx_asset_positions_category_id '
          'ON asset_lots_or_positions (category_id);',
      'CREATE INDEX IF NOT EXISTS idx_asset_positions_account_id '
          'ON asset_lots_or_positions (account_id);',
      'CREATE INDEX IF NOT EXISTS idx_asset_positions_asset_id '
          'ON asset_lots_or_positions (asset_id);',
      'CREATE INDEX IF NOT EXISTS idx_asset_trades_position_executed '
          'ON asset_trade_records (position_id, executed_at DESC);',

      // Split Template Items
      'CREATE INDEX IF NOT EXISTS idx_split_template_items_template '
          'ON split_template_items (template_id, sort_order);',
    ];

    for (final sql in indexStatements) {
      await customStatement(sql);
    }
  }

  Future<void> _createIntegrityTriggers() async {
    const triggerStatements = [
      // Enforce child category_type inheritance on insert.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_categories_inherit_type_insert
      BEFORE INSERT ON categories
      WHEN NEW.parent_id IS NOT NULL
      BEGIN
        SELECT CASE
          WHEN (SELECT category_type FROM categories WHERE id = NEW.parent_id) != NEW.category_type
          THEN RAISE(ABORT, 'Child category_type must match parent category_type')
        END;
      END;
      ''',

      // Enforce child category_type inheritance on reparent/type update.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_categories_inherit_type_update
      BEFORE UPDATE OF parent_id, category_type ON categories
      WHEN NEW.parent_id IS NOT NULL
      BEGIN
        SELECT CASE
          WHEN (SELECT category_type FROM categories WHERE id = NEW.parent_id) != NEW.category_type
          THEN RAISE(ABORT, 'Child category_type must match parent category_type')
        END;
      END;
      ''',

      // Prevent orphaned type mismatch when changing a parent's category_type.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_categories_prevent_type_change_with_children
      BEFORE UPDATE OF category_type ON categories
      WHEN OLD.category_type != NEW.category_type
        AND EXISTS (SELECT 1 FROM categories WHERE parent_id = NEW.id)
      BEGIN
        SELECT RAISE(ABORT, 'Cannot change category_type of a category that has children');
      END;
      ''',

      // Enforce ledger_entries.currency == accounts.currency on insert.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_ledger_entries_currency_match_insert
      BEFORE INSERT ON ledger_entries
      BEGIN
        SELECT CASE
          WHEN (SELECT currency FROM accounts WHERE id = NEW.account_id) != NEW.currency
          THEN RAISE(ABORT, 'ledger_entries.currency must match accounts.currency')
        END;
      END;
      ''',

      // Enforce ledger_entries.currency == accounts.currency on update.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_ledger_entries_currency_match_update
      BEFORE UPDATE OF account_id, currency ON ledger_entries
      BEGIN
        SELECT CASE
          WHEN (SELECT currency FROM accounts WHERE id = NEW.account_id) != NEW.currency
          THEN RAISE(ABORT, 'ledger_entries.currency must match accounts.currency')
        END;
      END;
      ''',

      // Enforce asset_lots_or_positions currency match and non-negative units on insert.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_asset_positions_guard_insert
      BEFORE INSERT ON asset_lots_or_positions
      BEGIN
        SELECT CASE
          WHEN (SELECT currency FROM accounts WHERE id = NEW.account_id) != NEW.currency
          THEN RAISE(ABORT, 'asset_lots_or_positions.currency must match accounts.currency')
        END;
        SELECT CASE
          WHEN substr(NEW.units_held, 1, 1) = '-'
          THEN RAISE(ABORT, 'units_held cannot be negative')
        END;
      END;
      ''',

      // Enforce asset_lots_or_positions currency match and non-negative units on update.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_asset_positions_guard_update
      BEFORE UPDATE OF account_id, currency, units_held ON asset_lots_or_positions
      BEGIN
        SELECT CASE
          WHEN (SELECT currency FROM accounts WHERE id = NEW.account_id) != NEW.currency
          THEN RAISE(ABORT, 'asset_lots_or_positions.currency must match accounts.currency')
        END;
        SELECT CASE
          WHEN substr(NEW.units_held, 1, 1) = '-'
          THEN RAISE(ABORT, 'units_held cannot be negative')
        END;
      END;
      ''',

      // Lock account native currency once financial rows reference the account.
      '''
      CREATE TRIGGER IF NOT EXISTS trg_accounts_lock_currency_when_used
      BEFORE UPDATE OF currency ON accounts
      WHEN OLD.currency != NEW.currency
        AND (
          EXISTS (SELECT 1 FROM ledger_entries WHERE account_id = NEW.id)
          OR EXISTS (SELECT 1 FROM asset_lots_or_positions WHERE account_id = NEW.id)
        )
      BEGIN
        SELECT RAISE(ABORT, 'Cannot change account currency after ledger or position entries exist');
      END;
      ''',
    ];

    for (final sql in triggerStatements) {
      await customStatement(sql);
    }
  }

  Future<void> _seedDefaultSettings() async {
    final now = DateTime.now().toUtc();
    await into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(
        key: 'base_currency',
        value: 'IDR',
        updatedAt: now,
      ),
    );
  }
}
