import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/local_database_key_service.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/domain/utils/backup_key_generator.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sq;

class _InMemoryKeyDriver implements DatabaseKeyStorageDriver {
  final Map<String, String> _map = {};

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String value) async => _map[key] = value;
}

class _SeqIds implements IdGenerator {
  int _n = 0;
  @override
  String nextId() => 'enc-${++_n}';
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mm_local_enc_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('LocalDatabaseKeyService generates and reuses 256-bit hex device key', () async {
    final driver = _InMemoryKeyDriver();
    final service = LocalDatabaseKeyService(driver: driver);

    final first = await service.ensureDeviceDatabaseKey();
    final second = await service.ensureDeviceDatabaseKey();

    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(first), isTrue);
    expect(second, first);
    expect(await service.readExistingDatabaseKey(), first);
  });

  test('migrates plaintext SQLite DB cleanly into SQLCipher and round-trips encrypted backup import', () async {
    final dbPath = p.join(tempDir.path, 'moneymanager.db');
    final driver = _InMemoryKeyDriver();
    final keyService = LocalDatabaseKeyService(driver: driver);
    final deviceKey = await keyService.ensureDeviceDatabaseKey();

    // 1. Seed a legacy plaintext SQLite database.
    final plainDb = AppDatabase(NativeDatabase(File(dbPath)));
    final accountRepo = AccountRepositoryImpl(plainDb.accountDao, _SeqIds());
    await accountRepo.createAccount(
      name: 'Main Wallet',
      accountType: AccountType.daily,
      currency: 'IDR',
    );
    await plainDb.close();

    expect(
      await LocalDatabaseKeyService.isPlaintextSqliteFile(File(dbPath)),
      isTrue,
    );

    final randomBytesFile = File(p.join(tempDir.path, 'encrypted_blob.db'));
    await randomBytesFile.writeAsBytes(List<int>.generate(64, (i) => i ^ 0xA5));
    expect(
      await LocalDatabaseKeyService.isPlaintextSqliteFile(randomBytesFile),
      isFalse,
    );

    final probePlain = sq.sqlite3.open(dbPath);
    final sqlCipherSupported =
        LocalDatabaseKeyService.isSqlCipherAvailable(probePlain);
    probePlain.dispose();

    // 2. Migrate plaintext -> SQLCipher when SQLCipher is compiled in; on
    // desktop host runtimes using vanilla sqlite3.dll without SQLCipher, verify
    // migration degrades safely without corrupting the existing DB.
    final migrated =
        await LocalDatabaseKeyService.migratePlaintextDatabaseIfNeeded(
      dbPath: dbPath,
      encryptionKey: deviceKey,
    );
    if (!sqlCipherSupported) {
      expect(migrated, isFalse);
      final intactDb = AppDatabase(NativeDatabase(File(dbPath)));
      try {
        final rows = await intactDb.select(intactDb.accounts).get();
        expect(rows.map((a) => a.name), ['Main Wallet']);
      } finally {
        await intactDb.close();
      }
      return;
    }

    expect(migrated, isTrue);
    expect(
      await LocalDatabaseKeyService.isPlaintextSqliteFile(File(dbPath)),
      isFalse,
    );

    // Re-running migration is a safe no-op.
    final secondAttempt =
        await LocalDatabaseKeyService.migratePlaintextDatabaseIfNeeded(
      dbPath: dbPath,
      encryptionKey: deviceKey,
    );
    expect(secondAttempt, isFalse);

    // Opening without key fails cleanly.
    final unauthProbe = sq.sqlite3.open(dbPath);
    try {
      expect(
        () => unauthProbe.select('SELECT count(*) FROM accounts;'),
        throwsA(isA<sq.SqliteException>()),
      );
    } finally {
      unauthProbe.dispose();
    }

    // 3. Open encrypted DB with deviceKey, export backup with separate recovery
    // key, wipe local DB data, then import backup re-encrypted with deviceKey.
    final escapedKey = deviceKey.replaceAll("'", "''");
    final encDb1 = AppDatabase(
      NativeDatabase(
        File(dbPath),
        setup: (raw) {
          raw.execute("PRAGMA key = '$escapedKey';");
          raw.execute('PRAGMA cipher_compatibility = 4;');
        },
      ),
    );
    final accountsBefore = await encDb1.select(encDb1.accounts).get();
    expect(accountsBefore.map((a) => a.name), ['Main Wallet']);

    final backupPath = p.join(tempDir.path, 'cloud_or_local_backup.db');
    final recoveryKey = BackupKeyGenerator.generate();
    final dao1 = BackupDao(
      encDb1,
      resolveActiveDbPath: () async => dbPath,
      resolveTargetDbKey: () async => deviceKey,
    );
    await dao1.exportEncryptedDatabase(
      destinationPath: backupPath,
      passphrase: recoveryKey,
    );

    // Delete account in live DB, then restore from encrypted backup.
    await encDb1.delete(encDb1.accounts).go();
    expect(await encDb1.select(encDb1.accounts).get(), isEmpty);

    await dao1.importEncryptedDatabase(
      sourcePath: backupPath,
      passphrase: recoveryKey,
    );

    // Restored DB file on disk MUST remain SQLCipher encrypted (not plaintext!).
    expect(
      await LocalDatabaseKeyService.isPlaintextSqliteFile(File(dbPath)),
      isFalse,
    );

    final encDb2 = AppDatabase(
      NativeDatabase(
        File(dbPath),
        setup: (raw) {
          raw.execute("PRAGMA key = '$escapedKey';");
          raw.execute('PRAGMA cipher_compatibility = 4;');
        },
      ),
    );
    try {
      final restoredAccounts = await encDb2.select(encDb2.accounts).get();
      expect(restoredAccounts.map((a) => a.name), ['Main Wallet']);
    } finally {
      await encDb2.close();
    }
  });
}
