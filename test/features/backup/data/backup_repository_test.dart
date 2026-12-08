import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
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
  late LedgerRepositoryImpl ledgerRepo;
  late Directory tempDir;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    final ids = _SeqIds();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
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
}
