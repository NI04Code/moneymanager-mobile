import 'dart:io';

import 'package:csv/csv.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:sqlite3/sqlite3.dart' as sq;

class BackupDao {
  BackupDao(this._db, {Future<String> Function()? resolveActiveDbPath})
      : _resolveActiveDbPath = resolveActiveDbPath;

  final AppDatabase _db;
  final Future<String> Function()? _resolveActiveDbPath;

  Future<void> exportEncryptedDatabase({
    required String destinationPath,
    required String passphrase,
  }) async {
    final destFile = File(destinationPath);
    if (!await destFile.parent.exists()) {
      await destFile.parent.create(recursive: true);
    }
    if (await destFile.exists()) {
      await destFile.delete();
    }

    final escapedPath = destinationPath.replaceAll("'", "''");
    final escapedPass = passphrase.replaceAll("'", "''");

    await _db.customStatement(
      "ATTACH DATABASE '$escapedPath' AS backup_db KEY '$escapedPass';",
    );
    try {
      await _db.customSelect("SELECT sqlcipher_export('backup_db');").get();
    } finally {
      await _db.customStatement('DETACH DATABASE backup_db;');
    }
  }

  Future<void> importEncryptedDatabase({
    required String sourcePath,
    required String passphrase,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Backup file does not exist.');
    }

    // Verify passphrase and schema integrity before touching active database.
    final probe = sq.sqlite3.open(sourcePath, mode: sq.OpenMode.readOnly);
    try {
      final escapedPass = passphrase.replaceAll("'", "''");
      probe.execute("PRAGMA key = '$escapedPass';");
      probe.execute('PRAGMA cipher_compatibility = 4;');
      final result = probe.select(
        "SELECT count(*) AS cnt FROM sqlite_master WHERE type = 'table' AND name = 'ledger_entries';",
      );
      if (result.isEmpty || (result.first['cnt'] as int) < 1) {
        throw const FormatException(
          'Backup file does not contain a valid MoneyManager ledger schema.',
        );
      }
    } finally {
      probe.dispose();
    }

    final targetPath = _resolveActiveDbPath != null
        ? await _resolveActiveDbPath()
        : null;
    if (targetPath == null || targetPath.isEmpty) {
      throw StateError('No persistent database path configured for import.');
    }

    await _db.close();
    final stagingFile = File('$targetPath.import_tmp');
    if (await stagingFile.exists()) {
      await stagingFile.delete();
    }
    await sourceFile.copy(stagingFile.path);
    await stagingFile.rename(targetPath);
  }

  Future<String> exportLedgerCsv({
    required String destinationPath,
  }) async {
    final rows = await _db.customSelect(
      '''
      SELECT
        t.id AS tx_id,
        t.occurred_at AS occurred_at,
        t.tx_type AS tx_type,
        t.description AS description,
        a.name AS account_name,
        c.name AS category_name,
        le.entry_role AS entry_role,
        le.amount_minor AS amount_minor,
        le.currency AS currency,
        le.fx_rate_to_base AS fx_rate_to_base,
        t.base_currency AS base_currency,
        COALESCE(le.memo, '') AS memo
      FROM ledger_entries le
      INNER JOIN transactions t ON t.id = le.transaction_id
      INNER JOIN accounts a ON a.id = le.account_id
      INNER JOIN categories c ON c.id = le.category_id
      ORDER BY t.occurred_at DESC, t.created_at DESC, le.created_at ASC
      ''',
    ).get();

    final csvRows = <List<dynamic>>[
      [
        'transaction_id',
        'occurred_at_utc',
        'tx_type',
        'description',
        'account',
        'category',
        'entry_role',
        'amount',
        'currency',
        'fx_rate_to_base',
        'base_currency',
        'memo',
      ],
    ];

    for (final r in rows) {
      final occurredAt = DateTime.fromMillisecondsSinceEpoch(
        r.read<int>('occurred_at'),
        isUtc: true,
      ).toIso8601String();
      final currency = r.read<String>('currency');
      final amountMinor = r.read<int>('amount_minor');
      final amountDecimal = DecimalMath.minorUnitsToDecimal(
        amountMinor,
        currency,
      );

      csvRows.add([
        r.read<String>('tx_id'),
        occurredAt,
        r.read<String>('tx_type'),
        r.read<String>('description'),
        r.read<String>('account_name'),
        r.read<String>('category_name'),
        r.read<String>('entry_role'),
        amountDecimal.toString(),
        currency,
        r.read<String>('fx_rate_to_base'),
        r.read<String>('base_currency'),
        r.read<String>('memo'),
      ]);
    }

    final csvContent = const ListToCsvConverter().convert(csvRows);
    final file = File(destinationPath);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsString(csvContent);
    return file.path;
  }
}
