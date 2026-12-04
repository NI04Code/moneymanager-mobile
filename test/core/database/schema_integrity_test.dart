import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';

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
            accountType: 'bank',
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
              categoryId: 'cat-exp',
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
            categoryId: 'cat-exp',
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
}
