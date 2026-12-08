import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

void _configureSqlCipherInIsolate() {
  if (Platform.isAndroid) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
}

/// Opens the persistent local SQLite database with optional SQLCipher
/// encryption.
///
/// When [encryptionPassphrase] is non-null and non-empty, SQLCipher's
/// `PRAGMA key` is applied in the database `setup` callback before any tables
/// are queried. When omitted, the database operates as standard unencrypted
/// SQLite while remaining upgradeable in-place via backup export/rekey.
QueryExecutor openPersistentConnection({
  String fileName = 'moneymanager.db',
  String? encryptionPassphrase,
}) {
  return LazyDatabase(() async {
    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
      open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    }

    final dbDir = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(dbDir.path, fileName));

    return NativeDatabase.createInBackground(
      dbFile,
      isolateSetup: _configureSqlCipherInIsolate,
      setup: (rawDb) {
        if (encryptionPassphrase != null && encryptionPassphrase.isNotEmpty) {
          final escaped = encryptionPassphrase.replaceAll("'", "''");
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
