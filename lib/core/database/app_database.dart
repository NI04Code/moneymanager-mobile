import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';
import 'package:moneymanager_mobile/core/database/tables/tables.dart';
import 'package:moneymanager_mobile/features/accounts/data/datasources/account_dao.dart';
import 'package:moneymanager_mobile/features/analytics/data/datasources/segregated_analytics_dao.dart';
import 'package:moneymanager_mobile/features/auto_capture/data/datasources/auto_capture_dao.dart';
import 'package:moneymanager_mobile/features/categories/data/datasources/category_dao.dart';
import 'package:moneymanager_mobile/features/investments/data/datasources/investment_dao.dart';
import 'package:moneymanager_mobile/features/ledger/data/datasources/ledger_dao.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/market_cache_dao.dart';
import 'package:moneymanager_mobile/features/recurring/data/datasources/recurring_dao.dart';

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
    RecurringWorkflows,
    RecurringWorkflowSteps,
    CaptureAccountRules,
    CaptureCategoryRules,
    CapturedNotifications,
  ],
  daos: [
    AccountDao,
    CategoryDao,
    InvestmentDao,
    LedgerDao,
    MarketCacheDao,
    SegregatedAnalyticsDao,
    RecurringDao,
    AutoCaptureDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      beforeOpen: (details) async {
        // Foreign keys must be enabled per SQLite connection after migrations.
        await customStatement('PRAGMA foreign_keys = ON;');
      },
      onCreate: (m) async {
        await m.createAll();
        await _createIndexes();
        await _createRecurringIndexes();
        await _createAutoCaptureIndexes();
        await _createIntegrityTriggers();
        await _seedDefaultSettings();
      },
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await _ensureMonthlyBudgetCapColumn(m);
        }
        if (from < 4) {
          await _migrateToWorkspaceV4(m);
        }
        if (from < 5) {
          await _ensureBudgetCapCurrencyColumn(m);
        }
        if (from < 6) {
          await _migrateToRootOnlyCapsV6(m);
        }
        if (from < 7) {
          await _migrateToRecurringV7(m);
        }
        if (from < 8) {
          await _migrateToStockProvidersV8(m);
        }
        if (from < 9) {
          await _migrateToNonExchangeAssetsV9(m);
        }
        if (from < 10) {
          await _migrateToAutoCaptureV10(m);
        }
      },
    );
  }

  Future<void> _migrateToAutoCaptureV10(Migrator m) async {
    final accCols = await customSelect("PRAGMA table_info('accounts');").get();
    final hasSubtype = accCols.any((r) => r.read<String>('name') == 'subtype');
    if (!hasSubtype) {
      await customStatement(
        "ALTER TABLE accounts ADD COLUMN subtype TEXT NOT NULL DEFAULT 'other' "
        "CHECK (subtype IN ('bank', 'e_wallet', 'credit_card', 'cash', 'brokerage', 'other'));",
      );
      await customStatement(
        "UPDATE accounts SET subtype = 'brokerage' WHERE account_type = 'investment';",
      );
    }

    for (final entry in <(String, TableInfo<Table, dynamic>)>[
      ('capture_account_rules', captureAccountRules),
      ('capture_category_rules', captureCategoryRules),
      ('captured_notifications', capturedNotifications),
    ]) {
      final exists = await customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name = '${entry.$1}';",
      ).getSingleOrNull();
      if (exists == null) {
        await m.createTable(entry.$2);
      }
    }
    await _createAutoCaptureIndexes();
  }

  Future<void> _createAutoCaptureIndexes() async {
    const indexes = [
      'CREATE INDEX IF NOT EXISTS idx_capture_account_rules_active '
          'ON capture_account_rules (is_active, priority DESC);',
      'CREATE INDEX IF NOT EXISTS idx_capture_category_rules_active '
          'ON capture_category_rules (is_active, priority DESC);',
      'CREATE INDEX IF NOT EXISTS idx_captured_notifications_status_received '
          'ON captured_notifications (status, received_at DESC);',
      'CREATE INDEX IF NOT EXISTS idx_captured_notifications_dedup '
          'ON captured_notifications (dedup_key, received_at DESC);',
    ];
    for (final sql in indexes) {
      await customStatement(sql);
    }
  }

  Future<void> _migrateToNonExchangeAssetsV9(Migrator m) async {
    final assetMaster = await customSelect(
      "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'assets';",
    ).getSingleOrNull();
    if (assetMaster == null) {
      await m.createTable(assets);
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_assets_source_staleness '
        'ON assets (price_source, is_manual_override, last_price_at);',
      );
      return;
    }
    final assetSql = (assetMaster.read<String?>('sql') ?? '').toLowerCase();
    final cols = await customSelect("PRAGMA table_info('assets');").get();
    final colNames = cols.map((r) => r.read<String>('name')).toSet();

    final needsRebuild = !assetSql.contains("'deposito'") ||
        !colNames.contains('unit_label') ||
        !colNames.contains('interest_rate_bps') ||
        !colNames.contains('maturity_date');
    if (!needsRebuild) return;

    await _dropIntegrityTriggers();

    final extIdExpr = colNames.contains('external_id') ? 'external_id' : 'NULL';
    final lastPriceAtExpr =
        colNames.contains('last_price_at') ? 'last_price_at' : 'NULL';
    final manualExpr = colNames.contains('is_manual_override')
        ? 'COALESCE(is_manual_override, 0)'
        : '0';
    final unitLabelExpr =
        colNames.contains('unit_label') ? 'unit_label' : 'NULL';
    final rateBpsExpr =
        colNames.contains('interest_rate_bps') ? 'interest_rate_bps' : 'NULL';
    final maturityExpr =
        colNames.contains('maturity_date') ? 'maturity_date' : 'NULL';

    await customStatement('DROP TABLE IF EXISTS assets_migrated;');
    await customStatement('''
      CREATE TABLE assets_migrated (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL CHECK (length(name) BETWEEN 1 AND 120),
        asset_class TEXT NOT NULL CHECK (asset_class IN (
          'stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'deposito', 'other'
        )),
        currency TEXT NOT NULL CHECK (length(trim(currency)) >= 3 AND length(currency) BETWEEN 3 AND 6),
        price_source TEXT NOT NULL CHECK (price_source IN (
          'yahoo', 'finnhub', 'twelve_data', 'eodhd', 'coingecko', 'manual'
        )),
        external_id TEXT NULL,
        last_price TEXT NOT NULL DEFAULT '0',
        last_price_at INTEGER NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        unit_label TEXT NULL,
        interest_rate_bps INTEGER NULL,
        maturity_date INTEGER NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    ''');
    await customStatement('''
      INSERT INTO assets_migrated (
        id, ticker, name, asset_class, currency, price_source,
        external_id, last_price, last_price_at, is_manual_override,
        unit_label, interest_rate_bps, maturity_date,
        created_at, updated_at
      )
      SELECT
        id,
        UPPER(trim(ticker)),
        CASE
          WHEN length(trim(name)) = 0 THEN UPPER(trim(ticker))
          ELSE substr(trim(name), 1, 120)
        END,
        CASE
          WHEN lower(trim(asset_class)) IN (
            'stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'deposito', 'other'
          ) THEN lower(trim(asset_class))
          ELSE 'other'
        END,
        CASE
          WHEN length(trim(currency)) < 3 THEN 'IDR'
          ELSE upper(substr(trim(currency), 1, 6))
        END,
        CASE
          WHEN lower(trim(price_source)) IN (
            'yahoo', 'finnhub', 'twelve_data', 'eodhd', 'coingecko', 'manual'
          ) THEN lower(trim(price_source))
          ELSE 'yahoo'
        END,
        $extIdExpr,
        COALESCE(NULLIF(trim(last_price), ''), '0'),
        $lastPriceAtExpr,
        $manualExpr,
        $unitLabelExpr,
        $rateBpsExpr,
        $maturityExpr,
        created_at,
        updated_at
      FROM assets;
    ''');
    await customStatement('DROP TABLE assets;');
    await customStatement('ALTER TABLE assets_migrated RENAME TO assets;');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_assets_source_staleness '
      'ON assets (price_source, is_manual_override, last_price_at);',
    );
    await _createIntegrityTriggers();
  }

  Future<void> _migrateToStockProvidersV8(Migrator m) async {
    final assetMaster = await customSelect(
      "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'assets';",
    ).getSingleOrNull();
    if (assetMaster == null) {
      await m.createTable(assets);
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_assets_source_staleness '
        'ON assets (price_source, is_manual_override, last_price_at);',
      );
      return;
    }
    final assetSql = (assetMaster.read<String?>('sql') ?? '').toLowerCase();
    final cols = await customSelect("PRAGMA table_info('assets');").get();
    final colNames = cols.map((r) => r.read<String>('name')).toSet();

    final needsRebuild = !assetSql.contains("'finnhub'") ||
        !assetSql.contains("'twelve_data'") ||
        !assetSql.contains("'eodhd'") ||
        !colNames.contains('external_id');
    if (!needsRebuild) return;

    final extIdExpr = colNames.contains('external_id') ? 'external_id' : 'NULL';
    final lastPriceAtExpr =
        colNames.contains('last_price_at') ? 'last_price_at' : 'NULL';
    final manualExpr = colNames.contains('is_manual_override')
        ? 'COALESCE(is_manual_override, 0)'
        : '0';

    await customStatement('DROP TABLE IF EXISTS assets_migrated;');
    await customStatement('''
      CREATE TABLE assets_migrated (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL CHECK (length(name) BETWEEN 1 AND 120),
        asset_class TEXT NOT NULL CHECK (asset_class IN (
          'stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'other'
        )),
        currency TEXT NOT NULL CHECK (length(trim(currency)) >= 3 AND length(currency) BETWEEN 3 AND 6),
        price_source TEXT NOT NULL CHECK (price_source IN (
          'yahoo', 'finnhub', 'twelve_data', 'eodhd', 'coingecko', 'manual'
        )),
        external_id TEXT NULL,
        last_price TEXT NOT NULL DEFAULT '0',
        last_price_at INTEGER NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
    ''');
    await customStatement('''
      INSERT INTO assets_migrated (
        id, ticker, name, asset_class, currency, price_source,
        external_id, last_price, last_price_at, is_manual_override,
        created_at, updated_at
      )
      SELECT
        id,
        UPPER(trim(ticker)),
        CASE
          WHEN length(trim(name)) = 0 THEN UPPER(trim(ticker))
          ELSE substr(trim(name), 1, 120)
        END,
        CASE
          WHEN lower(trim(asset_class)) IN (
            'stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'other'
          ) THEN lower(trim(asset_class))
          ELSE 'other'
        END,
        CASE
          WHEN length(trim(currency)) < 3 THEN 'IDR'
          ELSE upper(substr(trim(currency), 1, 6))
        END,
        CASE
          WHEN lower(trim(price_source)) IN (
            'yahoo', 'finnhub', 'twelve_data', 'eodhd', 'coingecko', 'manual'
          ) THEN lower(trim(price_source))
          ELSE 'yahoo'
        END,
        $extIdExpr,
        COALESCE(NULLIF(trim(last_price), ''), '0'),
        $lastPriceAtExpr,
        $manualExpr,
        created_at,
        updated_at
      FROM assets;
    ''');
    await customStatement('DROP TABLE assets;');
    await customStatement('ALTER TABLE assets_migrated RENAME TO assets;');
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_assets_source_staleness '
      'ON assets (price_source, is_manual_override, last_price_at);',
    );
  }

  Future<void> _migrateToRecurringV7(Migrator m) async {
    final wfTable = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'recurring_workflows';",
    ).getSingleOrNull();
    if (wfTable == null) {
      await m.createTable(recurringWorkflows);
    }
    final stepTable = await customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'recurring_workflow_steps';",
    ).getSingleOrNull();
    if (stepTable == null) {
      await m.createTable(recurringWorkflowSteps);
    }
    await _createRecurringIndexes();
  }

  Future<void> _createRecurringIndexes() async {
    const recurringIndexes = [
      'CREATE INDEX IF NOT EXISTS idx_recurring_workflows_due '
          'ON recurring_workflows (is_active, next_run_at);',
      'CREATE INDEX IF NOT EXISTS idx_recurring_workflow_steps_workflow '
          'ON recurring_workflow_steps (workflow_id, sort_order);',
    ];
    for (final sql in recurringIndexes) {
      await customStatement(sql);
    }
  }

  Future<void> _ensureMonthlyBudgetCapColumn(Migrator m) async {
    final cols = await customSelect("PRAGMA table_info('categories');").get();
    final hasCol = cols.any(
      (r) => r.read<String>('name') == 'monthly_budget_cap',
    );
    if (!hasCol) {
      await m.addColumn(categories, categories.monthlyBudgetCapMinor);
    }
  }

  Future<void> _ensureBudgetCapCurrencyColumn(Migrator m) async {
    final cols = await customSelect("PRAGMA table_info('categories');").get();
    final hasCol = cols.any(
      (r) => r.read<String>('name') == 'budget_cap_currency',
    );
    if (!hasCol) {
      await m.addColumn(categories, categories.budgetCapCurrency);
    }
  }

  Future<void> _dropCategoryTriggers() async {
    const triggers = [
      'trg_categories_inherit_type_insert',
      'trg_categories_inherit_type_update',
      'trg_categories_prevent_type_change_with_children',
    ];
    for (final trg in triggers) {
      await customStatement('DROP TRIGGER IF EXISTS $trg;');
    }
  }

  Future<void> _dropIntegrityTriggers() async {
    // Drop every integrity trigger referencing tables before rebuilding them so
    // SQLite schema checks never hit missing/stale trigger targets during
    // DROP TABLE / ALTER TABLE ... RENAME TO.
    const dropTriggers = [
      'trg_accounts_lock_currency_when_used',
      'trg_ledger_entries_currency_match_insert',
      'trg_ledger_entries_currency_match_update',
      'trg_asset_positions_guard_insert',
      'trg_asset_positions_guard_update',
    ];
    for (final trg in dropTriggers) {
      await customStatement('DROP TRIGGER IF EXISTS $trg;');
    }
    await _dropCategoryTriggers();
  }

  Future<void> _migrateToWorkspaceV4(Migrator m) async {
    await _ensureMonthlyBudgetCapColumn(m);
    await _dropIntegrityTriggers();

    // 1. Idempotently rebuild accounts only if constraints or rows need v3/v4 alignment.
    final accMaster = await customSelect(
      "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'accounts';",
    ).getSingleOrNull();
    final accSql = (accMaster?.read<String?>('sql') ?? '').toLowerCase();
    final badAccRows = await customSelect(
      "SELECT COUNT(*) AS cnt FROM accounts WHERE account_type NOT IN ('daily', 'investment');",
    ).getSingle();
    final needsAccountRebuild = !accSql.contains("'daily'") ||
        !accSql.contains("'investment'") ||
        accSql.contains("'bank'") ||
        badAccRows.read<int>('cnt') > 0;

    if (needsAccountRebuild) {
      await customStatement('DROP TABLE IF EXISTS accounts_v3;');
      await customStatement('DROP TABLE IF EXISTS accounts_migrated;');
      await customStatement('''
        CREATE TABLE accounts_migrated (
          id TEXT NOT NULL PRIMARY KEY,
          name TEXT NOT NULL CHECK (length(name) BETWEEN 1 AND 100),
          account_type TEXT NOT NULL CHECK (account_type IN ('daily', 'investment')),
          currency TEXT NOT NULL CHECK (length(trim(currency)) >= 3 AND length(currency) BETWEEN 3 AND 6),
          icon TEXT NULL,
          color_hex TEXT NULL,
          is_archived INTEGER NOT NULL DEFAULT 0,
          sort_order INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
      ''');
      await customStatement('''
        INSERT INTO accounts_migrated (
          id, name, account_type, currency, icon, color_hex,
          is_archived, sort_order, created_at, updated_at
        )
        SELECT
          id,
          CASE
            WHEN length(trim(name)) = 0 THEN 'Account'
            ELSE substr(trim(name), 1, 100)
          END,
          CASE
            WHEN lower(trim(account_type)) IN ('broker', 'investment')
              THEN 'investment'
            ELSE 'daily'
          END,
          CASE
            WHEN length(trim(currency)) < 3 THEN 'IDR'
            ELSE upper(substr(trim(currency), 1, 6))
          END,
          icon,
          color_hex,
          COALESCE(is_archived, 0),
          COALESCE(sort_order, 0),
          created_at,
          updated_at
        FROM accounts;
      ''');
      await customStatement('DROP TABLE accounts;');
      await customStatement('ALTER TABLE accounts_migrated RENAME TO accounts;');
    }

    // 2. Idempotently rebuild ledger_entries only if category_id is still NOT NULL.
    final ledgerCols =
        await customSelect("PRAGMA table_info('ledger_entries');").get();
    final categoryCol = ledgerCols.where(
      (r) => r.read<String>('name') == 'category_id',
    );
    final categoryStillNotNull =
        categoryCol.isNotEmpty && categoryCol.first.read<int>('notnull') == 1;

    if (categoryStillNotNull) {
      await customStatement('DROP TABLE IF EXISTS ledger_entries_v3;');
      await customStatement('DROP TABLE IF EXISTS ledger_entries_migrated;');
      await customStatement('''
        CREATE TABLE ledger_entries_migrated (
          id TEXT NOT NULL PRIMARY KEY,
          transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
          account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
          category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
          entry_role TEXT NOT NULL CHECK (entry_role IN (
            'inflow', 'outflow', 'transfer_out', 'transfer_in',
            'reallocation_out', 'reallocation_in',
            'asset_buy_cash', 'asset_buy_fee',
            'asset_sell_proceeds', 'asset_sell_fee',
            'dividend_yield', 'dividend_fee', 'adjustment'
          )),
          amount_minor INTEGER NOT NULL CHECK (amount_minor <> 0),
          currency TEXT NOT NULL CHECK (length(trim(currency)) >= 3 AND length(currency) BETWEEN 3 AND 6),
          fx_rate_to_base TEXT NOT NULL,
          memo TEXT NULL,
          created_at INTEGER NOT NULL
        );
      ''');
      await customStatement('''
        INSERT INTO ledger_entries_migrated (
          id, transaction_id, account_id, category_id, entry_role,
          amount_minor, currency, fx_rate_to_base, memo, created_at
        )
        SELECT
          id, transaction_id, account_id, category_id, entry_role,
          amount_minor, currency, fx_rate_to_base, memo, created_at
        FROM ledger_entries;
      ''');
      await customStatement('DROP TABLE ledger_entries;');
      await customStatement(
        'ALTER TABLE ledger_entries_migrated RENAME TO ledger_entries;',
      );
    }

    await _createIndexes();
    await _createIntegrityTriggers();
    await _seedDefaultSettings(ignoreExisting: true);
  }

  Future<void> _migrateToRootOnlyCapsV6(Migrator m) async {
    await _ensureMonthlyBudgetCapColumn(m);
    await _ensureBudgetCapCurrencyColumn(m);

    final catMaster = await customSelect(
      "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = 'categories';",
    ).getSingleOrNull();
    final catSql = (catMaster?.read<String?>('sql') ?? '').toLowerCase();
    final badCapRow = await customSelect(
      "SELECT COUNT(*) AS cnt FROM categories WHERE monthly_budget_cap IS NOT NULL AND (parent_id IS NOT NULL OR category_type <> 'expense');",
    ).getSingle();

    final needsRebuild =
        !catSql.contains('monthly_budget_cap is null') ||
            badCapRow.read<int>('cnt') > 0;
    if (!needsRebuild) return;

    await _dropCategoryTriggers();
    await customStatement('DROP TABLE IF EXISTS categories_migrated;');
    await customStatement('''
      CREATE TABLE categories_migrated (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        name TEXT NOT NULL CHECK (length(name) BETWEEN 1 AND 100),
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        budget_cap_currency TEXT NOT NULL DEFAULT 'IDR',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        CHECK (category_type IN ('expense', 'savings', 'investment')),
        CHECK (depth >= 0),
        CHECK (parent_id IS NULL OR parent_id <> id),
        CHECK (monthly_budget_cap IS NULL OR (parent_id IS NULL AND category_type = 'expense'))
      );
    ''');
    await customStatement('''
      INSERT INTO categories_migrated (
        id, parent_id, name, category_type, depth, icon, color_hex,
        is_archived, sort_order, monthly_budget_cap, budget_cap_currency,
        created_at, updated_at
      )
      SELECT
        id,
        parent_id,
        CASE
          WHEN length(trim(name)) = 0 THEN 'Category'
          ELSE substr(trim(name), 1, 100)
        END,
        category_type,
        depth,
        icon,
        color_hex,
        COALESCE(is_archived, 0),
        COALESCE(sort_order, 0),
        CASE
          WHEN parent_id IS NULL AND category_type = 'expense'
            THEN monthly_budget_cap
          ELSE NULL
        END,
        CASE
          WHEN length(trim(COALESCE(budget_cap_currency, ''))) = 0 THEN 'IDR'
          ELSE upper(substr(trim(budget_cap_currency), 1, 6))
        END,
        created_at,
        updated_at
      FROM categories
      ORDER BY depth ASC, sort_order ASC;
    ''');
    await customStatement('DROP TABLE categories;');
    await customStatement(
      'ALTER TABLE categories_migrated RENAME TO categories;',
    );

    await _createCategoryIndexes();
    await _createCategoryTriggers();
  }

  Future<void> _createCategoryIndexes() async {
    const categoryIndexes = [
      'CREATE INDEX IF NOT EXISTS idx_categories_parent_id '
          'ON categories (parent_id);',
      'CREATE INDEX IF NOT EXISTS idx_categories_type_archived '
          'ON categories (category_type, is_archived, sort_order);',
    ];
    for (final sql in categoryIndexes) {
      await customStatement(sql);
    }
  }

  Future<void> _createIndexes() async {
    await _createCategoryIndexes();
    const indexStatements = [
      // Accounts
      'CREATE INDEX IF NOT EXISTS idx_accounts_archived_sort '
          'ON accounts (is_archived, sort_order);',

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

  Future<void> _createCategoryTriggers() async {
    const categoryTriggers = [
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
    ];
    for (final sql in categoryTriggers) {
      await customStatement(sql);
    }
  }

  Future<void> _createIntegrityTriggers() async {
    await _createCategoryTriggers();
    const triggerStatements = [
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

  Future<void> _seedDefaultSettings({bool ignoreExisting = false}) async {
    final now = DateTime.now().toUtc();
    final mode =
        ignoreExisting ? InsertMode.insertOrIgnore : InsertMode.insertOrReplace;
    final defaults = [
      AppSettingsCompanion.insert(
        key: 'base_currency',
        value: 'IDR',
        updatedAt: now,
      ),
      AppSettingsCompanion.insert(
        key: 'theme_mode',
        value: 'system',
        updatedAt: now,
      ),
      AppSettingsCompanion.insert(
        key: 'hide_balances_default',
        value: 'false',
        updatedAt: now,
      ),
    ];
    for (final entry in defaults) {
      await into(appSettings).insert(entry, mode: mode);
    }
  }
}
