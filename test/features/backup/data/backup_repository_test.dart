import 'dart:convert';
import 'dart:io';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:moneymanager_mobile/features/backup/domain/utils/backup_key_generator.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:path/path.dart' as p;

class _SeqIds implements IdGenerator {
  int _n = 0;
  @override
  String nextId() => 'b-${++_n}';
}

void main() {
  late AppDatabase db;
  late BackupRepositoryImpl backupRepo;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late InvestmentRepositoryImpl investmentRepo;
  late LedgerRepositoryImpl ledgerRepo;
  late Directory tempDir;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    final ids = _SeqIds();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    investmentRepo = InvestmentRepositoryImpl(db.investmentDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
    backupRepo = BackupRepositoryImpl(BackupDao(db));
    tempDir = await Directory.systemTemp.createTemp('mm_backup_test_');
    await db.select(db.appSettings).get();
  });

  tearDown(() async {
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('exports double-entry ledger rows to CSV with exact precision', () async {
    final now = DateTime.utc(2026, 12, 4, 10, 0);
    final acc = (await accountRepo.createAccount(
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final cat = (await categoryRepo.createCategory(
      name: 'Salary Bucket',
      rootCategoryType: CategoryType.savings,
    ))
        .valueOrNull!;

    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: acc.id,
        splits: [
          CategorySplitAllocation(categoryId: cat.id, amountMinor: 2500000),
        ],
        occurredAt: now,
        description: 'December Salary',
      ),
    );

    final csvPath = p.join(tempDir.path, 'ledger.csv');
    final res = await backupRepo.exportLedgerCsv(destinationPath: csvPath);
    expect(res.isSuccess, isTrue);

    final content = await File(csvPath).readAsString();
    expect(content, contains('transaction_id,occurred_at_utc,tx_type'));
    expect(content, contains('December Salary'));
    expect(content, contains('Bank BCA'));
    expect(content, contains('Salary Bucket'));
    expect(content, contains('2500000'));
  });

  test('exports double-entry ledger rows to JSON including uncategorized inflows',
      () async {
    final now = DateTime.utc(2026, 12, 4, 11, 0);
    final acc = (await accountRepo.createAccount(
      name: 'Bank Mandiri',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;

    final depRes = await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: acc.id,
        amountMinor: 1500000,
        occurredAt: now,
        description: 'Client Invoice',
      ),
    );
    expect(depRes.isSuccess, isTrue);

    final jsonPath = p.join(tempDir.path, 'ledger.json');
    final res = await backupRepo.exportLedgerJson(destinationPath: jsonPath);
    expect(res.isSuccess, isTrue);

    final decoded =
        jsonDecode(await File(jsonPath).readAsString()) as Map<String, dynamic>;
    expect(decoded['exported_at_utc'], isNotNull);
    final entries = decoded['entries'] as List<dynamic>;
    expect(entries.length, 1);
    final row = entries.first as Map<String, dynamic>;
    expect(row['description'], 'Client Invoice');
    expect(row['account'], 'Bank Mandiri');
    expect(row['category'], 'Uncategorized');
    expect(row['amount_minor'], 1500000);
  });

  test('rejects short passphrase on encrypted backup export', () async {
    final res = await backupRepo.exportEncryptedDatabase(
      destinationPath: p.join(tempDir.path, 'out.db'),
      passphrase: '123',
    );
    expect(res.failureOrNull, isA<ValidationFailure>());
  });

  test(
      'CSV & JSON export transaction_note plus investment trades and holdings without fee-row duplication',
      () async {
    final now = DateTime.utc(2026, 12, 19, 10, 0);
    final invAcc = (await accountRepo.createAccount(
      name: 'Nanovest',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final invCat = (await categoryRepo.createCategory(
      name: 'IDX Stocks',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;
    final bbca = (await investmentRepo.createAsset(
      ticker: 'BBCA',
      name: 'Bank BCA',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(9000),
    ))
        .valueOrNull!;

    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: invAcc.id,
        amountMinor: 2000000,
        occurredAt: now,
        description: 'Top up',
        note: 'Initial funding',
      ),
    );
    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: invAcc.id,
        categoryId: invCat.id,
        assetId: bbca.id,
        units: Decimal.fromInt(100),
        unitPrice: Decimal.fromInt(9000),
        feeMinor: 1500,
        occurredAt: now.add(const Duration(minutes: 1)),
        description: 'Buy BBCA',
        note: 'Long term core holding',
      ),
    );

    final csvPath = p.join(tempDir.path, 'inv_ledger.csv');
    final csvRes = await backupRepo.exportLedgerCsv(destinationPath: csvPath);
    expect(csvRes.isSuccess, isTrue);
    final csvContent = await File(csvPath).readAsString();
    expect(csvContent, contains('transaction_note'));
    expect(csvContent, contains('asset_ticker,asset_name,asset_class'));
    expect(csvContent, contains('Long term core holding'));
    expect(csvContent, contains('BBCA'));
    // Fee row should not duplicate trade_units '100': occurs only on asset_buy_cash row.
    expect('BBCA,Bank BCA,stock,100,9000,1500,0'.allMatches(csvContent).length, 1);

    final jsonPath = p.join(tempDir.path, 'inv_ledger.json');
    final jsonRes = await backupRepo.exportLedgerJson(destinationPath: jsonPath);
    expect(jsonRes.isSuccess, isTrue);
    final decoded =
        jsonDecode(await File(jsonPath).readAsString()) as Map<String, dynamic>;

    final holdings = decoded['investment_holdings'] as List<dynamic>;
    expect(holdings.length, 1);
    final h = holdings.first as Map<String, dynamic>;
    expect(h['account'], 'Nanovest');
    expect(h['category'], 'IDX Stocks');
    expect(h['ticker'], 'BBCA');
    expect(h['units_held'], '100');
    expect(h['cost_basis_minor'], 901500);

    final trades = decoded['investment_trades'] as List<dynamic>;
    expect(trades.length, 1);
    final tr = trades.first as Map<String, dynamic>;
    expect(tr['trade_type'], 'buy');
    expect(tr['ticker'], 'BBCA');
    expect(tr['units'], '100');
    expect(tr['fee_minor'], 1500);
    expect(tr['transaction_note'], 'Long term core holding');
  });

  test('BackupKeyGenerator generates distinct grouped 24-char recovery keys',
      () {
    final keys = List.generate(10, (_) => BackupKeyGenerator.generate());
    for (final k in keys) {
      expect(
        RegExp(r'^[2-9A-HJ-NP-Z]{4}(-[2-9A-HJ-NP-Z]{4}){5}$').hasMatch(k),
        isTrue,
      );
      expect(k.length, 29);
    }
    expect(keys.toSet().length, 10);
  });

  test(
      'BackupKeyGenerator.candidateKeys normalizes dashless and lowercase recovery keys',
      () {
    expect(
      BackupKeyGenerator.candidateKeys('4k8mp2q9r7t3v5w6x9y2z3a4'),
      ['4k8mp2q9r7t3v5w6x9y2z3a4', '4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4'],
    );
    expect(
      BackupKeyGenerator.candidateKeys('  4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4  '),
      ['4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4'],
    );
    expect(
      BackupKeyGenerator.candidateKeys('my-legacy-passphrase'),
      ['my-legacy-passphrase'],
    );
  });

  test('importEncryptedDatabase returns clean user-friendly error messages',
      () async {
    final persistentBackupRepo = BackupRepositoryImpl(
      BackupDao(
        db,
        resolveActiveDbPath: () async => p.join(tempDir.path, 'active.db'),
      ),
    );

    final emptyField = await persistentBackupRepo.importEncryptedDatabase(
      sourcePath: '',
      passphrase: 'key',
    );
    expect(emptyField.failureOrNull, isA<ValidationFailure>());
    expect(
      emptyField.failureOrNull!.message,
      'Select a backup file and enter your recovery key.',
    );

    final missingPath = p.join(tempDir.path, 'does_not_exist.db');
    final missingRes = await persistentBackupRepo.importEncryptedDatabase(
      sourcePath: missingPath,
      passphrase: '4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4',
    );
    expect(missingRes.failureOrNull, isA<NotFoundFailure>());
    expect(
      missingRes.failureOrNull!.message,
      'Selected backup file does not exist.',
    );

    final corruptFile = File(p.join(tempDir.path, 'corrupt.db'));
    await corruptFile.writeAsString('not-a-sqlite-file');
    final badKeyOrCorrupt = await persistentBackupRepo.importEncryptedDatabase(
      sourcePath: corruptFile.path,
      passphrase: '4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4',
    );
    expect(badKeyOrCorrupt.failureOrNull, isA<DatabaseFailure>());
    expect(
      badKeyOrCorrupt.failureOrNull!.message,
      'Incorrect recovery key or invalid backup file.',
    );
    expect(
      badKeyOrCorrupt.failureOrNull!.message.contains('SqliteException'),
      isFalse,
    );
  });
}
