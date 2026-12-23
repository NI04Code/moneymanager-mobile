import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    // Trigger schema creation & beforeOpen pragmas.
    await db.select(db.appSettings).get();
  });

  tearDown(() async {
    await db.close();
  });

  test('seeds default base_currency setting on create', () async {
    final row = await (db.select(db.appSettings)
          ..where((t) => t.key.equals('base_currency')))
        .getSingle();
    expect(row.value, 'IDR');
  });

  test('enforces child category_type inheritance via SQLite trigger', () async {
    final now = DateTime.now().toUtc();
    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: 'cat-inv',
            name: 'Investments',
            categoryType: 'investment',
            createdAt: now,
            updatedAt: now,
          ),
        );

    // Matching child succeeds.
    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: 'cat-inv-us',
            parentId: const Value('cat-inv'),
            name: 'US Tech ETFs',
            categoryType: 'investment',
            depth: const Value(1),
            createdAt: now,
            updatedAt: now,
          ),
        );

    // Mismatched child fails trigger.
    await expectLater(
      db.into(db.categories).insert(
            CategoriesCompanion.insert(
              id: 'cat-bad',
              parentId: const Value('cat-inv'),
              name: 'Food',
              categoryType: 'expense',
              depth: const Value(1),
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsException,
    );
  });

  test('enforces ledger_entries.currency == accounts.currency and Option A position uniqueness',
      () async {
    final now = DateTime.now().toUtc();

    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc-bca',
            name: 'Bank BCA',
            accountType: 'daily',
            currency: 'IDR',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: 'cat-exp',
            name: 'Monthly Expense',
            categoryType: 'expense',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx-1',
            txType: 'deposit',
            occurredAt: now,
            baseCurrency: 'IDR',
            txCurrency: 'IDR',
            fxRateToBase: Decimal.one,
            createdAt: now,
          ),
        );

    // Currency mismatch fails trigger.
    await expectLater(
      db.into(db.ledgerEntries).insert(
            LedgerEntriesCompanion.insert(
              id: 'le-bad',
              transactionId: 'tx-1',
              accountId: 'acc-bca',
              categoryId: const Value('cat-exp'),
              entryRole: 'inflow',
              amountMinor: 10000,
              currency: 'USD',
              fxRateToBase: Decimal.parse('16000'),
              createdAt: now,
            ),
          ),
      throwsException,
    );

    // Matching currency succeeds and locks account currency.
    await db.into(db.ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: 'le-ok',
            transactionId: 'tx-1',
            accountId: 'acc-bca',
            categoryId: const Value('cat-exp'),
            entryRole: 'inflow',
            amountMinor: 5000000,
            currency: 'IDR',
            fxRateToBase: Decimal.one,
            createdAt: now,
          ),
        );

    await expectLater(
      (db.update(db.accounts)..where((t) => t.id.equals('acc-bca')))
          .write(const AccountsCompanion(currency: Value('USD'))),
      throwsException,
    );

    // Option A: duplicate (account_id, category_id, asset_id) is rejected.
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'asset-bbca',
            ticker: 'BBCA.JK',
            name: 'Bank Central Asia',
            assetClass: 'stock',
            currency: 'IDR',
            priceSource: 'yahoo',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await db.into(db.assetLotsOrPositions).insert(
          AssetLotsOrPositionsCompanion.insert(
            id: 'pos-1',
            accountId: 'acc-bca',
            categoryId: 'cat-exp',
            assetId: 'asset-bbca',
            currency: 'IDR',
            updatedAt: now,
          ),
        );

    await expectLater(
      db.into(db.assetLotsOrPositions).insert(
            AssetLotsOrPositionsCompanion.insert(
              id: 'pos-dup',
              accountId: 'acc-bca',
              categoryId: 'cat-exp',
              assetId: 'asset-bbca',
              currency: 'IDR',
              updatedAt: now,
            ),
          ),
      throwsException,
    );
  });

  test('supports monthly_budget_cap and schema v3 workspace/nullable category rules',
      () async {
    final now = DateTime.now().toUtc();
    expect(db.schemaVersion, 10);

    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: 'cat-food',
            name: 'Food & Dining',
            categoryType: 'expense',
            monthlyBudgetCapMinor: const Value(5000000),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final row = await (db.select(db.categories)
          ..where((t) => t.id.equals('cat-food')))
        .getSingle();
    expect(row.monthlyBudgetCapMinor, 5000000);

    // Legacy account_type values are rejected under schema v3.
    await expectLater(
      db.into(db.accounts).insert(
            AccountsCompanion.insert(
              id: 'acc-legacy',
              name: 'Legacy Bank',
              accountType: 'bank',
              currency: 'IDR',
              createdAt: now,
              updatedAt: now,
            ),
          ),
      throwsException,
    );

    // Nullable categoryId is allowed for account-only inflows / transfers.
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc-daily',
            name: 'Daily BCA',
            accountType: 'daily',
            currency: 'IDR',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            id: 'tx-uncat',
            txType: 'deposit',
            occurredAt: now,
            baseCurrency: 'IDR',
            txCurrency: 'IDR',
            fxRateToBase: Decimal.one,
            createdAt: now,
          ),
        );
    await db.into(db.ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: 'le-uncat',
            transactionId: 'tx-uncat',
            accountId: 'acc-daily',
            categoryId: const Value(null),
            entryRole: 'inflow',
            amountMinor: 1000000,
            currency: 'IDR',
            fxRateToBase: Decimal.one,
            createdAt: now,
          ),
        );
    final entries = await db.select(db.ledgerEntries).get();
    expect(entries.single.categoryId, isNull);
  });

  test('migrates schema v2 database cleanly to v3', () async {
    final raw = sqlite3.openInMemory();
    final nowMs = DateTime.utc(2026, 12, 1).millisecondsSinceEpoch;
    raw.execute('''
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL CHECK (account_type IN ('bank', 'ewallet', 'broker', 'cash')),
        currency TEXT NOT NULL,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE assets (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        asset_class TEXT NOT NULL,
        currency TEXT NOT NULL,
        price_source TEXT NOT NULL,
        external_id TEXT NULL,
        last_price TEXT NOT NULL DEFAULT '0',
        last_price_at INTEGER NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        tx_type TEXT NOT NULL,
        occurred_at INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        note TEXT NULL,
        base_currency TEXT NOT NULL,
        tx_currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        external_ref TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE ledger_entries (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        entry_role TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        memo TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE asset_lots_or_positions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
        units_held TEXT NOT NULL DEFAULT '0',
        total_cost_basis_minor INTEGER NOT NULL DEFAULT 0,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        total_dividends_minor INTEGER NOT NULL DEFAULT 0,
        currency TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE asset_trade_records (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
        position_id TEXT NOT NULL REFERENCES asset_lots_or_positions(id) ON DELETE RESTRICT,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
        trade_type TEXT NOT NULL,
        units TEXT NOT NULL,
        unit_price TEXT NOT NULL,
        gross_amount_minor INTEGER NOT NULL,
        fee_minor INTEGER NOT NULL DEFAULT 0,
        net_cash_impact_minor INTEGER NOT NULL,
        cost_basis_delta_minor INTEGER NOT NULL,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        executed_at INTEGER NOT NULL
      );
      CREATE TABLE fx_rates (
        base_currency TEXT NOT NULL,
        quote_currency TEXT NOT NULL,
        rate TEXT NOT NULL,
        source TEXT NOT NULL,
        fetched_at INTEGER NOT NULL,
        PRIMARY KEY (base_currency, quote_currency)
      );
      CREATE TABLE split_templates (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE split_template_items (
        id TEXT NOT NULL PRIMARY KEY,
        template_id TEXT NOT NULL REFERENCES split_templates(id) ON DELETE CASCADE,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        percentage_bps INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      );
      CREATE TABLE app_settings (
        key TEXT NOT NULL PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      );

      INSERT INTO accounts VALUES ('a-bank', 'BCA', 'bank', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      INSERT INTO accounts VALUES ('a-wallet', 'GoPay', 'ewallet', 'IDR', NULL, NULL, 0, 1, $nowMs, $nowMs);
      INSERT INTO accounts VALUES ('a-broker', 'Stockbit', 'broker', 'IDR', NULL, NULL, 0, 2, $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-food', NULL, 'Food', 'expense', 0, NULL, NULL, 0, 0, NULL, $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-idx', NULL, 'IDX Stocks', 'investment', 0, NULL, NULL, 0, 1, NULL, $nowMs, $nowMs);
      INSERT INTO assets VALUES ('ast-1', 'BBCA.JK', 'Bank Central Asia', 'stock', 'IDR', 'yahoo', 'BBCA.JK', '9500', $nowMs, 0, $nowMs, $nowMs);
      INSERT INTO transactions VALUES ('t-1', 'deposit', $nowMs, 'Init', NULL, 'IDR', 'IDR', '1', NULL, $nowMs);
      INSERT INTO ledger_entries VALUES ('l-1', 't-1', 'a-bank', 'c-food', 'inflow', 500000, 'IDR', '1', NULL, $nowMs);
      INSERT INTO asset_lots_or_positions VALUES ('pos-1', 'a-broker', 'c-idx', 'ast-1', '10', 95000000, 0, 0, 'IDR', $nowMs);
      INSERT INTO app_settings VALUES ('base_currency', 'USD', $nowMs);
      PRAGMA user_version = 2;
    ''');

    final upgraded = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => upgraded.close());

    final accs = await upgraded.select(upgraded.accounts).get();
    final byId = {for (final a in accs) a.id: a.accountType};
    expect(byId['a-bank'], 'daily');
    expect(byId['a-wallet'], 'daily');
    expect(byId['a-broker'], 'investment');

    final preserved = await upgraded.select(upgraded.ledgerEntries).get();
    expect(preserved.single.amountMinor, 500000);
    expect(preserved.single.categoryId, 'c-food');

    final positions =
        await upgraded.select(upgraded.assetLotsOrPositions).get();
    expect(positions.single.accountId, 'a-broker');
    expect(positions.single.unitsHeld, Decimal.fromInt(10));

    // Preserved custom base_currency ('USD') and seeded missing defaults.
    final settings = {
      for (final s in await upgraded.select(upgraded.appSettings).get())
        s.key: s.value,
    };
    expect(settings['base_currency'], 'USD');
    expect(settings['theme_mode'], 'system');
    expect(settings['hide_balances_default'], 'false');

    // Foreign keys pass cleanly after migration.
    final fkViolations =
        await upgraded.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);
  });

  test('migrates v3 database with stale accounts CHECK constraint cleanly to v4',
      () async {
    final nowMs = DateTime.utc(2026, 12, 4).millisecondsSinceEpoch;
    final raw = sqlite3.openInMemory();
    raw.execute('''
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL CHECK (length(name) BETWEEN 1 AND 100),
        account_type TEXT NOT NULL CHECK (account_type IN ('bank', 'ewallet', 'broker', 'cash')),
        currency TEXT NOT NULL CHECK (length(trim(currency)) >= 3 AND length(currency) BETWEEN 3 AND 6),
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE assets (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        asset_class TEXT NOT NULL,
        currency TEXT NOT NULL,
        price_source TEXT NOT NULL,
        external_id TEXT NULL,
        last_price TEXT NOT NULL DEFAULT '0',
        last_price_at INTEGER NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        tx_type TEXT NOT NULL,
        occurred_at INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        note TEXT NULL,
        base_currency TEXT NOT NULL,
        tx_currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        external_ref TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE ledger_entries (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        entry_role TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        memo TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE asset_lots_or_positions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
        currency TEXT NOT NULL,
        units_held TEXT NOT NULL DEFAULT '0',
        total_cost_basis_minor INTEGER NOT NULL DEFAULT 0,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        total_dividends_minor INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE asset_trade_records (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL UNIQUE,
        position_id TEXT NOT NULL,
        trade_type TEXT NOT NULL,
        units TEXT NOT NULL,
        unit_price TEXT NOT NULL,
        gross_amount_minor INTEGER NOT NULL,
        fee_minor INTEGER NOT NULL DEFAULT 0,
        net_cash_impact_minor INTEGER NOT NULL,
        cost_basis_delta_minor INTEGER NOT NULL,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        executed_at INTEGER NOT NULL
      );
      CREATE TABLE fx_rates (
        base_currency TEXT NOT NULL,
        quote_currency TEXT NOT NULL,
        rate TEXT NOT NULL,
        source TEXT NOT NULL,
        fetched_at INTEGER NOT NULL,
        PRIMARY KEY (base_currency, quote_currency)
      );
      CREATE TABLE split_templates (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE split_template_items (
        id TEXT NOT NULL PRIMARY KEY,
        template_id TEXT NOT NULL REFERENCES split_templates(id) ON DELETE CASCADE,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        percentage_bps INTEGER NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      );
      CREATE TABLE app_settings (
        key TEXT NOT NULL PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      );
      INSERT INTO accounts VALUES ('a-legacy', 'Cash', 'cash', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      PRAGMA user_version = 3;
    ''');

    final db = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => db.close());

    final accs = await db.select(db.accounts).get();
    expect(accs.single.accountType, 'daily');

    // Inserting a new 'investment' account now succeeds without CHECK error.
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'a-inv-new',
            name: 'Moomoo',
            accountType: 'investment',
            currency: 'USD',
            createdAt: DateTime.utc(2026, 12, 8),
            updatedAt: DateTime.utc(2026, 12, 8),
          ),
        );
    final all = await db.select(db.accounts).get();
    expect(all.length, 2);
  });

  test(
      'onUpgrade v4->v5 adds budget_cap_currency defaulting to IDR on existing rows',
      () async {
    final raw = sqlite3.openInMemory();
    final nowMs = DateTime.utc(2026, 12, 8).millisecondsSinceEpoch;
    raw.execute('''
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL CHECK (account_type IN ('daily', 'investment')),
        currency TEXT NOT NULL,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      INSERT INTO categories VALUES ('c-food', NULL, 'Food', 'expense', 0, NULL, NULL, 0, 0, 1000000, $nowMs, $nowMs);
      PRAGMA user_version = 4;
    ''');

    final migratedDb = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => migratedDb.close());

    final cats = await migratedDb.select(migratedDb.categories).get();
    expect(cats.single.monthlyBudgetCapMinor, 1000000);
    expect(cats.single.budgetCapCurrency, 'IDR');

    final fkViolations =
        await migratedDb.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);
  });

  test(
      'onUpgrade v5->v6 clears child/non-expense caps, enforces root-only CHECK, and preserves FK data',
      () async {
    final raw = sqlite3.openInMemory();
    final nowMs = DateTime.utc(2026, 12, 9).millisecondsSinceEpoch;
    raw.execute('''
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL CHECK (account_type IN ('daily', 'investment')),
        currency TEXT NOT NULL,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        budget_cap_currency TEXT NOT NULL DEFAULT 'IDR',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE assets (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        asset_class TEXT NOT NULL,
        currency TEXT NOT NULL,
        price_source TEXT NOT NULL,
        last_price TEXT NULL,
        last_price_at INTEGER NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        tx_type TEXT NOT NULL,
        description TEXT NULL,
        occurred_at INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE ledger_entries (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        entry_role TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        memo TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE asset_lots_or_positions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
        currency TEXT NOT NULL,
        units_held TEXT NOT NULL DEFAULT '0',
        total_cost_basis_minor INTEGER NOT NULL DEFAULT 0,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        total_dividends_minor INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      INSERT INTO accounts VALUES ('a-bca', 'BCA', 'daily', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      INSERT INTO accounts VALUES ('a-rdn', 'RDN', 'investment', 'IDR', NULL, NULL, 0, 1, $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-food', NULL, 'Food', 'expense', 0, NULL, NULL, 0, 0, 1000000, 'IDR', $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-grab', 'c-food', 'Grab', 'expense', 1, NULL, NULL, 0, 0, 500000, 'IDR', $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-inv', NULL, 'Stocks', 'investment', 0, NULL, NULL, 0, 1, 2000000, 'IDR', $nowMs, $nowMs);
      INSERT INTO assets VALUES ('as-bbca', 'BBCA.JK', 'BCA', 'stock', 'IDR', 'yahoo', '10000', $nowMs, 0, $nowMs, $nowMs);
      INSERT INTO transactions VALUES ('tx-1', 'expense', 'GrabFood', $nowMs, $nowMs, $nowMs);
      INSERT INTO ledger_entries VALUES ('le-1', 'tx-1', 'a-bca', 'c-grab', 'outflow', -35000, 'IDR', '1', NULL, $nowMs);
      INSERT INTO asset_lots_or_positions VALUES ('pos-1', 'a-rdn', 'c-inv', 'as-bbca', 'IDR', '10', 95000, 0, 0, $nowMs, $nowMs);
      PRAGMA user_version = 5;
    ''');

    final migratedDb = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => migratedDb.close());

    final cats = await migratedDb.select(migratedDb.categories).get();
    final food = cats.firstWhere((c) => c.id == 'c-food');
    final grab = cats.firstWhere((c) => c.id == 'c-grab');
    final inv = cats.firstWhere((c) => c.id == 'c-inv');
    expect(food.monthlyBudgetCapMinor, 1000000);
    expect(grab.monthlyBudgetCapMinor, isNull);
    expect(inv.monthlyBudgetCapMinor, isNull);

    // Existing ledger & position rows survive intact.
    expect((await migratedDb.select(migratedDb.ledgerEntries).get()).length, 1);
    expect(
      (await migratedDb.select(migratedDb.assetLotsOrPositions).get()).length,
      1,
    );

    // Zero FK violations across upgraded tables.
    final fkViolations =
        await migratedDb.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);

    // SQLite CHECK constraint now blocks inserting a cap on a child category.
    await expectLater(
      migratedDb.into(migratedDb.categories).insert(
            CategoriesCompanion.insert(
              id: 'c-gojek',
              parentId: const Value('c-food'),
              name: 'Gojek',
              categoryType: 'expense',
              depth: const Value(1),
              monthlyBudgetCapMinor: const Value(300000),
              createdAt: DateTime.utc(2026, 12, 9),
              updatedAt: DateTime.utc(2026, 12, 9),
            ),
          ),
      throwsException,
    );

    // Parent RESTRICT FK still blocks deleting a parent category that has children.
    await expectLater(
      (migratedDb.delete(migratedDb.categories)
            ..where((t) => t.id.equals('c-food')))
          .go(),
      throwsException,
    );
  });

  test(
      'onUpgrade v6->v7 adds recurring_workflows & recurring_workflow_steps cleanly with zero FK violations',
      () async {
    final raw = sqlite3.openInMemory();
    final nowMs = DateTime.utc(2026, 12, 10).millisecondsSinceEpoch;
    raw.execute('''
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL CHECK (account_type IN ('daily', 'investment')),
        currency TEXT NOT NULL,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        budget_cap_currency TEXT NOT NULL DEFAULT 'IDR',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        tx_type TEXT NOT NULL,
        occurred_at INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        note TEXT NULL,
        base_currency TEXT NOT NULL,
        tx_currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        external_ref TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE ledger_entries (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        entry_role TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        memo TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE asset_lots_or_positions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        asset_id TEXT NOT NULL,
        currency TEXT NOT NULL,
        units_held TEXT NOT NULL DEFAULT '0',
        total_cost_basis_minor INTEGER NOT NULL DEFAULT 0,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        total_dividends_minor INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE assets (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        asset_class TEXT NOT NULL,
        currency TEXT NOT NULL,
        price_source TEXT NOT NULL,
        last_price TEXT NULL,
        last_price_at INTEGER NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      INSERT INTO accounts VALUES ('a-bca', 'BCA', 'daily', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-food', NULL, 'Food', 'expense', 0, NULL, NULL, 0, 0, 1000000, 'IDR', $nowMs, $nowMs);
      INSERT INTO transactions VALUES ('tx-1', 'withdrawal', $nowMs, 'Lunch', NULL, 'IDR', 'IDR', '1', NULL, $nowMs);
      INSERT INTO ledger_entries VALUES ('le-1', 'tx-1', 'a-bca', 'c-food', 'outflow', -35000, 'IDR', '1', NULL, $nowMs);
      PRAGMA user_version = 6;
    ''');

    final migratedDb = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => migratedDb.close());

    // Existing rows survive cleanly.
    expect((await migratedDb.select(migratedDb.accounts).get()).length, 1);
    expect((await migratedDb.select(migratedDb.categories).get()).length, 1);
    expect((await migratedDb.select(migratedDb.ledgerEntries).get()).length, 1);

    // New scheduled records work and enforce CASCADE delete on steps.
    final created = DateTime.utc(2026, 12, 10);
    await migratedDb.into(migratedDb.recurringWorkflows).insert(
          RecurringWorkflowsCompanion.insert(
            id: 'wf-1',
            title: 'Monthly Subscription',
            frequency: 'monthly',
            dayOfMonth: const Value(15),
            startDate: created,
            executionBehavior: 'auto_post',
            nextRunAt: Value(DateTime.utc(2026, 12, 15)),
            createdAt: created,
            updatedAt: created,
          ),
        );
    await migratedDb.into(migratedDb.recurringWorkflowSteps).insert(
          RecurringWorkflowStepsCompanion.insert(
            id: 'wfs-1',
            workflowId: 'wf-1',
            stepType: 'withdrawal',
            amountMinor: const Value(186000),
            accountId: const Value('a-bca'),
            categoryId: const Value('c-food'),
          ),
        );

    final fkViolations =
        await migratedDb.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);

    await (migratedDb.delete(migratedDb.recurringWorkflows)
          ..where((t) => t.id.equals('wf-1')))
        .go();
    expect(
      await migratedDb.select(migratedDb.recurringWorkflowSteps).get(),
      isEmpty,
    );
  });

  test(
      'upgrading existing populated v7 SQLite database to v8 widens asset price_source check cleanly',
      () async {
    final nowMs = DateTime.utc(2026, 12, 10).millisecondsSinceEpoch;
    final raw = sqlite3.openInMemory();
    raw.execute('''
      PRAGMA foreign_keys = OFF;
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL,
        currency TEXT NOT NULL,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        budget_cap_currency TEXT NOT NULL DEFAULT 'IDR',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE assets (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        asset_class TEXT NOT NULL,
        currency TEXT NOT NULL,
        price_source TEXT NOT NULL CHECK (price_source IN ('yahoo', 'coingecko', 'manual')),
        external_id TEXT NULL,
        last_price TEXT NOT NULL DEFAULT '0',
        last_price_at INTEGER NULL,
        is_manual_override INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        tx_type TEXT NOT NULL,
        occurred_at INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        note TEXT NULL,
        base_currency TEXT NOT NULL,
        tx_currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        external_ref TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE ledger_entries (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        entry_role TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        memo TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE asset_lots_or_positions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
        currency TEXT NOT NULL,
        units_held TEXT NOT NULL DEFAULT '0',
        total_cost_basis_minor INTEGER NOT NULL DEFAULT 0,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        total_dividends_minor INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE recurring_workflows (
        id TEXT NOT NULL PRIMARY KEY,
        title TEXT NOT NULL,
        frequency TEXT NOT NULL,
        interval_count INTEGER NOT NULL DEFAULT 1,
        weekdays_csv TEXT NOT NULL DEFAULT '',
        day_of_month INTEGER NULL,
        month_of_year INTEGER NULL,
        start_date INTEGER NOT NULL,
        end_date INTEGER NULL,
        execution_behavior TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        next_run_at INTEGER NULL,
        last_run_at INTEGER NULL,
        last_error TEXT NULL,
        occurrences_completed INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE recurring_workflow_steps (
        id TEXT NOT NULL PRIMARY KEY,
        workflow_id TEXT NOT NULL REFERENCES recurring_workflows(id) ON DELETE CASCADE,
        sort_order INTEGER NOT NULL DEFAULT 0,
        step_type TEXT NOT NULL,
        amount_mode TEXT NOT NULL,
        amount_minor INTEGER NOT NULL DEFAULT 0,
        percent_basis_points INTEGER NOT NULL DEFAULT 0,
        account_id TEXT NULL,
        to_account_id TEXT NULL,
        category_id TEXT NULL,
        to_category_id TEXT NULL,
        asset_id TEXT NULL,
        units TEXT NULL,
        unit_price TEXT NULL,
        fee_minor INTEGER NOT NULL DEFAULT 0,
        memo TEXT NULL
      );
      INSERT INTO accounts VALUES ('a-rdn', 'Stockbit RDN', 'investment', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-inv', NULL, 'IDX Stocks', 'investment', 0, NULL, NULL, 0, 0, NULL, 'IDR', $nowMs, $nowMs);
      INSERT INTO assets VALUES ('asset-1', 'AADI', 'Adaro Minerals', 'stock', 'IDR', 'yahoo', NULL, '9125', $nowMs, 0, $nowMs, $nowMs);
      INSERT INTO transactions VALUES ('tx-1', 'deposit', $nowMs, 'Fund', NULL, 'IDR', 'IDR', '1', NULL, $nowMs);
      INSERT INTO ledger_entries VALUES ('le-1', 'tx-1', 'a-rdn', NULL, 'inflow', 5000000, 'IDR', '1', NULL, $nowMs);
      INSERT INTO asset_lots_or_positions VALUES ('pos-1', 'a-rdn', 'c-inv', 'asset-1', 'IDR', '100', 912500, 0, 0, $nowMs);
      PRAGMA user_version = 7;
    ''');

    final migratedDb = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => migratedDb.close());

    // Prior v7 asset, position, account, category, and ledger rows survive cleanly.
    final assets = await migratedDb.select(migratedDb.assets).get();
    expect(assets.length, 1);
    expect(assets.single.ticker, 'AADI');
    expect((await migratedDb.select(migratedDb.assetLotsOrPositions).get()).length, 1);

    // New official provider sources ('finnhub', 'twelve_data', 'eodhd') pass CHECK constraint.
    final ts = DateTime.utc(2026, 12, 14);
    await migratedDb.into(migratedDb.assets).insert(
          AssetsCompanion.insert(
            id: 'asset-2',
            ticker: 'NVDA',
            name: 'NVIDIA Corp',
            assetClass: 'stock',
            currency: 'USD',
            priceSource: 'finnhub',
            createdAt: ts,
            updatedAt: ts,
          ),
        );
    await migratedDb.into(migratedDb.assets).insert(
          AssetsCompanion.insert(
            id: 'asset-3',
            ticker: 'ADRO.JK',
            name: 'Alamtri',
            assetClass: 'stock',
            currency: 'IDR',
            priceSource: 'eodhd',
            createdAt: ts,
            updatedAt: ts,
          ),
        );

    final fkViolations =
        await migratedDb.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);
  });

  test(
      'upgrading existing populated v8 SQLite database to v9 adds deposito & asset metadata cleanly',
      () async {
    final nowMs = DateTime.utc(2026, 12, 17).millisecondsSinceEpoch;
    final raw = sqlite3.openInMemory();
    raw.execute('''
      PRAGMA foreign_keys = OFF;
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL,
        currency TEXT NOT NULL,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        budget_cap_currency TEXT NOT NULL DEFAULT 'IDR',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE assets (
        id TEXT NOT NULL PRIMARY KEY,
        ticker TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        asset_class TEXT NOT NULL CHECK (asset_class IN (
          'stock', 'etf', 'crypto', 'mutual_fund', 'bond', 'commodity', 'other'
        )),
        currency TEXT NOT NULL,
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
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        tx_type TEXT NOT NULL,
        occurred_at INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        note TEXT NULL,
        base_currency TEXT NOT NULL,
        tx_currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        external_ref TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE ledger_entries (
        id TEXT NOT NULL PRIMARY KEY,
        transaction_id TEXT NOT NULL REFERENCES transactions(id) ON DELETE CASCADE,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        entry_role TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        memo TEXT NULL,
        created_at INTEGER NOT NULL
      );
      CREATE TABLE asset_lots_or_positions (
        id TEXT NOT NULL PRIMARY KEY,
        account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
        category_id TEXT NOT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        asset_id TEXT NOT NULL REFERENCES assets(id) ON DELETE RESTRICT,
        currency TEXT NOT NULL,
        units_held TEXT NOT NULL DEFAULT '0',
        total_cost_basis_minor INTEGER NOT NULL DEFAULT 0,
        realized_pl_minor INTEGER NOT NULL DEFAULT 0,
        total_dividends_minor INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL
      );
      INSERT INTO accounts VALUES ('a-inv', 'Bank BCA', 'investment', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-inv', NULL, 'Low Risk', 'investment', 0, NULL, NULL, 0, 0, NULL, 'IDR', $nowMs, $nowMs);
      INSERT INTO assets VALUES ('asset-gold-v8', 'ANTAM', 'Antam Gold', 'commodity', 'IDR', 'manual', NULL, '1600000', $nowMs, 1, $nowMs, $nowMs);
      INSERT INTO transactions VALUES ('tx-1', 'asset_buy', $nowMs, 'Gold', NULL, 'IDR', 'IDR', '1', NULL, $nowMs);
      INSERT INTO ledger_entries VALUES ('le-1', 'tx-1', 'a-inv', 'c-inv', 'asset_buy_cash_out', -4000000, 'IDR', '1', NULL, $nowMs);
      INSERT INTO asset_lots_or_positions VALUES ('pos-1', 'a-inv', 'c-inv', 'asset-gold-v8', 'IDR', '2.5', 4000000, 0, 0, $nowMs);
      PRAGMA user_version = 8;
    ''');

    final migratedDb = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => migratedDb.close());

    final assets = await migratedDb.select(migratedDb.assets).get();
    expect(assets.length, 1);
    expect(assets.single.ticker, 'ANTAM');
    expect(assets.single.unitLabel, isNull);
    expect((await migratedDb.select(migratedDb.assetLotsOrPositions).get()).length, 1);

    final ts = DateTime.utc(2026, 12, 18);
    final maturity = DateTime.utc(2027, 3, 18);
    await migratedDb.into(migratedDb.assets).insert(
          AssetsCompanion.insert(
            id: 'asset-dep',
            ticker: 'DEP-BCA-3M',
            name: 'BCA Deposito 3M',
            assetClass: 'deposito',
            currency: 'IDR',
            priceSource: 'manual',
            lastPrice: Value(Decimal.one),
            isManualOverride: const Value(true),
            unitLabel: const Value(null),
            interestRateBps: const Value(450),
            maturityDate: Value(maturity),
            createdAt: ts,
            updatedAt: ts,
          ),
        );

    final dep = (await migratedDb.select(migratedDb.assets).get())
        .firstWhere((a) => a.id == 'asset-dep');
    expect(dep.assetClass, 'deposito');
    expect(dep.interestRateBps, 450);
    expect(dep.maturityDate, maturity);

    final fkViolations =
        await migratedDb.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);
  });

  test(
      'onUpgrade v9->v10 adds accounts.subtype and auto-capture tables cleanly without FK violations',
      () async {
    final raw = sqlite3.openInMemory();
    final nowMs = DateTime.utc(2026, 12, 20).millisecondsSinceEpoch;
    raw.execute('''
      CREATE TABLE accounts (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        account_type TEXT NOT NULL CHECK (account_type IN ('daily', 'investment')),
        currency TEXT NOT NULL,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE categories (
        id TEXT NOT NULL PRIMARY KEY,
        parent_id TEXT NULL REFERENCES categories(id) ON DELETE RESTRICT,
        name TEXT NOT NULL,
        category_type TEXT NOT NULL,
        depth INTEGER NOT NULL DEFAULT 0,
        icon TEXT NULL,
        color_hex TEXT NULL,
        is_archived INTEGER NOT NULL DEFAULT 0,
        sort_order INTEGER NOT NULL DEFAULT 0,
        monthly_budget_cap INTEGER NULL,
        budget_cap_currency TEXT NOT NULL DEFAULT 'IDR',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      );
      CREATE TABLE transactions (
        id TEXT NOT NULL PRIMARY KEY,
        tx_type TEXT NOT NULL,
        occurred_at INTEGER NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        note TEXT NULL,
        base_currency TEXT NOT NULL,
        tx_currency TEXT NOT NULL,
        fx_rate_to_base TEXT NOT NULL,
        external_ref TEXT NULL,
        created_at INTEGER NOT NULL
      );
      INSERT INTO accounts VALUES ('a-daily', 'BCA', 'daily', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      INSERT INTO accounts VALUES ('a-inv', 'Stockbit', 'investment', 'IDR', NULL, NULL, 0, 0, $nowMs, $nowMs);
      INSERT INTO categories VALUES ('c-jajan', NULL, 'Jajan', 'expense', 0, NULL, NULL, 0, 0, NULL, 'IDR', $nowMs, $nowMs);
      PRAGMA user_version = 9;
    ''');

    final migratedDb = AppDatabase(NativeDatabase.opened(raw));
    addTearDown(() async => migratedDb.close());

    final accs = await migratedDb.select(migratedDb.accounts).get();
    final daily = accs.firstWhere((a) => a.id == 'a-daily');
    final inv = accs.firstWhere((a) => a.id == 'a-inv');
    expect(daily.subtype, 'other');
    expect(inv.subtype, 'brokerage');

    final ts = DateTime.utc(2026, 12, 22);
    await migratedDb.into(migratedDb.captureAccountRules).insert(
          CaptureAccountRulesCompanion.insert(
            id: 'r-1',
            aliasPattern: 'gopay',
            accountId: 'a-daily',
            createdAt: ts,
            updatedAt: ts,
          ),
        );
    await migratedDb.into(migratedDb.captureCategoryRules).insert(
          CaptureCategoryRulesCompanion.insert(
            id: 'rc-1',
            keywordPattern: 'grabfood',
            categoryId: 'c-jajan',
            createdAt: ts,
            updatedAt: ts,
          ),
        );

    expect((await migratedDb.select(migratedDb.captureAccountRules).get()).length, 1);
    expect((await migratedDb.select(migratedDb.captureCategoryRules).get()).length, 1);

    final fkViolations =
        await migratedDb.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkViolations, isEmpty);
  });
}
