import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:moneymanager_mobile/core/database/local_database_key_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

void _configureSqlCipherInIsolate() {
  if (Platform.isAndroid) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
}

/// Opens the persistent local SQLite database with SQLCipher encryption.
///
/// Resolves (or creates) the per-device 256-bit key stored in Keystore /
/// Keychain via [LocalDatabaseKeyService], migrates any legacy plaintext DB
/// in place once, and applies `PRAGMA key` in `setup` before any tables are
/// queried.
QueryExecutor openPersistentConnection({
  String fileName = 'moneymanager.db',
  String? encryptionPassphrase,
  LocalDatabaseKeyService? keyService,
}) {
  return LazyDatabase(() async {
    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
      open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    }

    final dbDir = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(dbDir.path, fileName));

    final explicit = encryptionPassphrase?.trim();
    final activePassphrase = (explicit != null && explicit.isNotEmpty)
        ? explicit
        : await (keyService ?? LocalDatabaseKeyService())
            .ensureDeviceDatabaseKey();

    if (activePassphrase.isNotEmpty) {
      await LocalDatabaseKeyService.migratePlaintextDatabaseIfNeeded(
        dbPath: dbFile.path,
        encryptionKey: activePassphrase,
      );
    }

    return NativeDatabase.createInBackground(
      dbFile,
      isolateSetup: _configureSqlCipherInIsolate,
      setup: (rawDb) {
        if (activePassphrase.isNotEmpty) {
          final escaped = activePassphrase.replaceAll("'", "''");
          rawDb.execute("PRAGMA key = '$escaped';");
          rawDb.execute('PRAGMA cipher_compatibility = 4;');
        }
        // Keep foreign keys disabled during initial schema/onUpgrade transaction
        // so referenced table rebuilds succeed; AppDatabase.beforeOpen turns
        // PRAGMA foreign_keys = ON immediately afterward.
        rawDb.execute('PRAGMA foreign_keys = OFF;');
        rawDb.execute('PRAGMA journal_mode = WAL;');
        rawDb.execute('PRAGMA synchronous = NORMAL;');
      },
    );
  });
}

/// Opens an isolated in-memory SQLite database for DAO and schema integration
/// tests.
QueryExecutor openInMemoryConnection() {
  return NativeDatabase.memory(
    setup: (rawDb) {
      rawDb.execute('PRAGMA foreign_keys = ON;');
    },
  );
}
