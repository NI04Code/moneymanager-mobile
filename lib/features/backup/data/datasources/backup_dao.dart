import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/backup/domain/utils/backup_key_generator.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';
import 'package:sqlite3/sqlite3.dart' as sq;

class BackupDao {
  BackupDao(
    this._db, {
    Future<String> Function()? resolveActiveDbPath,
    Future<String?> Function()? resolveTargetDbKey,
  })  : _resolveActiveDbPath = resolveActiveDbPath,
        _resolveTargetDbKey = resolveTargetDbKey;

  final AppDatabase _db;
  final Future<String> Function()? _resolveActiveDbPath;
  final Future<String?> Function()? _resolveTargetDbKey;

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

    final userVerRows = await _db.customSelect('PRAGMA user_version;').get();
    final userVersion = userVerRows.isNotEmpty
        ? (userVerRows.first.data['user_version'] as int? ?? 0)
        : 0;

    await _db.customStatement(
      "ATTACH DATABASE '$escapedPath' AS backup_db KEY '$escapedPass';",
    );
    try {
      await _db.customStatement('PRAGMA backup_db.cipher_compatibility = 4;');
      await _db.customSelect("SELECT sqlcipher_export('backup_db');").get();
      if (userVersion > 0) {
        await _db.customStatement('PRAGMA backup_db.user_version = $userVersion;');
      }
    } finally {
      await _db.customStatement('DETACH DATABASE backup_db;');
    }

    await _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: 'last_backup_at',
            value: DateTime.now().toUtc().toIso8601String(),
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  Future<void> importEncryptedDatabase({
    required String sourcePath,
    required String passphrase,
  }) async {
    final sourceFile = File(sourcePath);
    if (!await sourceFile.exists()) {
      throw const FileSystemException('Backup file does not exist.');
    }

    final targetPath = _resolveActiveDbPath != null
        ? await _resolveActiveDbPath()
        : null;
    if (targetPath == null || targetPath.isEmpty) {
      throw StateError('No persistent database path configured for import.');
    }

    if (Platform.isAndroid) {
      await applyWorkaroundToOpenSqlCipherOnOldAndroidVersions();
      open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    }

    final candidates = BackupKeyGenerator.candidateKeys(passphrase);
    if (candidates.isEmpty) {
      throw const FormatException('Recovery key or passphrase is required.');
    }

    final stagingFile = File('$targetPath.import_tmp');
    final sourceCopy = File('$targetPath.src_tmp');
    await stagingFile.parent.create(recursive: true);
    if (await stagingFile.exists()) {
      await stagingFile.delete();
    }
    if (await sourceCopy.exists()) {
      await sourceCopy.delete();
    }
    await sourceFile.copy(sourceCopy.path);

    final targetKey =
        ((await _resolveTargetDbKey?.call()) ?? '').trim();

    try {
      // Open the writable temp copy (readWriteCreate) so `ATTACH DATABASE` can
      // create the staging file cleanly instead of failing with SQLITE_CANTOPEN (14)
      // under OpenMode.readOnly.
      final probe = _openAndVerifyEncryptedBackup(sourceCopy.path, candidates);
      try {
        final escapedStaging = stagingFile.path.replaceAll("'", "''");
        final userVerRows = probe.select('PRAGMA user_version;');
        final rawUserVersion = userVerRows.isNotEmpty
            ? (userVerRows.first['user_version'] as int? ?? 0)
            : 0;
        // Backups exported before user_version preservation may have header 0
        // despite containing tables; treat 0 as schema v1 so Drift runs its
        // idempotent onUpgrade steps instead of crashing in onCreate().
        final effectiveUserVersion = rawUserVersion > 0 ? rawUserVersion : 1;
        final attachKeyExpr = targetKey.isEmpty
            ? "KEY ''"
            : "KEY '${targetKey.replaceAll("'", "''")}'";
        probe.execute("ATTACH DATABASE '$escapedStaging' AS staging_db $attachKeyExpr;");
        try {
          if (targetKey.isNotEmpty) {
            probe.execute('PRAGMA staging_db.cipher_compatibility = 4;');
          }
          probe.execute("SELECT sqlcipher_export('staging_db');");
          probe.execute('PRAGMA staging_db.user_version = $effectiveUserVersion;');
        } finally {
          probe.execute('DETACH DATABASE staging_db;');
        }
      } catch (e) {
        if (await stagingFile.exists()) {
          await stagingFile.delete();
        }
        rethrow;
      } finally {
        probe.dispose();
      }
    } finally {
      if (await sourceCopy.exists()) {
        try {
          await sourceCopy.delete();
        } catch (_) {}
      }
    }

    // Sanity-check that the exported staging file opens cleanly with the target
    // database key before touching the live database file.
    final verifyStage = sq.sqlite3.open(stagingFile.path);
    try {
      if (targetKey.isNotEmpty) {
        final escapedTargetKey = targetKey.replaceAll("'", "''");
        verifyStage.execute("PRAGMA key = '$escapedTargetKey';");
        verifyStage.execute('PRAGMA cipher_compatibility = 4;');
      }
      final check = verifyStage.select(
        "SELECT count(*) AS cnt FROM sqlite_master WHERE type = 'table' AND name = 'ledger_entries';",
      );
      if (check.isEmpty || (check.first['cnt'] as int) < 1) {
        throw const FormatException(
          'Decrypted backup does not contain a valid ledger schema.',
        );
      }
    } finally {
      verifyStage.dispose();
    }

    await _db.close();
    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('$targetPath$suffix');
      if (await sidecar.exists()) {
        await sidecar.delete();
      }
    }

    final targetFile = File(targetPath);
    final backupOld = File('$targetPath.import_bak');
    if (await backupOld.exists()) {
      await backupOld.delete();
    }
    if (await targetFile.exists()) {
      await targetFile.rename(backupOld.path);
    }
    try {
      await stagingFile.rename(targetPath);
      if (await backupOld.exists()) {
        await backupOld.delete();
      }
    } catch (_) {
      if (await backupOld.exists() && !await targetFile.exists()) {
        await backupOld.rename(targetPath);
      }
      rethrow;
    }
  }

  sq.Database _openAndVerifyEncryptedBackup(
    String sourcePath,
    List<String> candidates,
  ) {
    Object? lastError;
    for (final candidate in candidates) {
      final probe = sq.sqlite3.open(sourcePath);
      try {
        final escapedPass = candidate.replaceAll("'", "''");
        probe.execute("PRAGMA key = '$escapedPass';");
        probe.execute('PRAGMA cipher_compatibility = 4;');
        final result = probe.select(
          "SELECT count(*) AS cnt FROM sqlite_master WHERE type = 'table' AND name = 'ledger_entries';",
        );
        if (result.isNotEmpty && (result.first['cnt'] as int) >= 1) {
          return probe;
        }
        probe.dispose();
        lastError = const FormatException(
          'Backup file does not contain a valid MoneyManager ledger schema.',
        );
      } catch (e) {
        probe.dispose();
        lastError = e;
      }
    }
    if (lastError is FormatException) {
      throw lastError;
    }
    throw FormatException(
      'Incorrect recovery key or invalid backup file ($lastError).',
    );
  }

  Future<List<Map<String, Object?>>> _fetchLedgerExportEntries() async {
    final rows = await _db.customSelect(
      '''
      SELECT
        t.id AS tx_id,
        t.occurred_at AS occurred_at,
        t.tx_type AS tx_type,
        t.description AS description,
        COALESCE(t.note, '') AS transaction_note,
        a.name AS account_name,
        COALESCE(c.name, 'Uncategorized') AS category_name,
        le.entry_role AS entry_role,
        le.amount_minor AS amount_minor,
        le.currency AS currency,
        le.fx_rate_to_base AS fx_rate_to_base,
        t.base_currency AS base_currency,
        COALESCE(le.memo, '') AS memo,
        COALESCE(ast.ticker, '') AS asset_ticker,
        COALESCE(ast.name, '') AS asset_name,
        COALESCE(ast.asset_class, '') AS asset_class,
        atr.units AS trade_units,
        atr.unit_price AS trade_unit_price,
        atr.fee_minor AS trade_fee_minor,
        atr.realized_pl_minor AS trade_realized_pl_minor
      FROM ledger_entries le
      INNER JOIN transactions t ON t.id = le.transaction_id
      INNER JOIN accounts a ON a.id = le.account_id
      LEFT JOIN categories c ON c.id = le.category_id
      LEFT JOIN asset_trade_records atr ON atr.transaction_id = t.id
      LEFT JOIN assets ast ON ast.id = atr.asset_id
      ORDER BY t.occurred_at DESC, t.created_at DESC, le.created_at ASC
      ''',
    ).get();

    return rows.map((r) {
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
      final entryRole = r.read<String>('entry_role');
      final isPrimaryTradeLeg = entryRole == 'asset_buy_cash' ||
          entryRole == 'asset_sell_proceeds' ||
          entryRole == 'dividend_yield';
      final tradeFeeMinor = r.read<int?>('trade_fee_minor');
      final realizedPlMinor = r.read<int?>('trade_realized_pl_minor');

      return {
        'transaction_id': r.read<String>('tx_id'),
        'occurred_at_utc': occurredAt,
        'tx_type': r.read<String>('tx_type'),
        'description': r.read<String>('description'),
        'transaction_note': r.read<String>('transaction_note'),
        'account': r.read<String>('account_name'),
        'category': r.read<String>('category_name'),
        'entry_role': entryRole,
        'amount': amountDecimal.toString(),
        'amount_minor': amountMinor,
        'currency': currency,
        'fx_rate_to_base': r.read<String>('fx_rate_to_base'),
        'base_currency': r.read<String>('base_currency'),
        'memo': r.read<String>('memo'),
        'asset_ticker': r.read<String>('asset_ticker'),
        'asset_name': r.read<String>('asset_name'),
        'asset_class': r.read<String>('asset_class'),
        'trade_units':
            isPrimaryTradeLeg ? (r.read<String?>('trade_units') ?? '') : '',
        'unit_price': isPrimaryTradeLeg
            ? (r.read<String?>('trade_unit_price') ?? '')
            : '',
        'trade_fee': isPrimaryTradeLeg && tradeFeeMinor != null
            ? DecimalMath.minorUnitsToDecimal(
                tradeFeeMinor,
                currency,
              ).toString()
            : '',
        'realized_pl': isPrimaryTradeLeg && realizedPlMinor != null
            ? DecimalMath.minorUnitsToDecimal(
                realizedPlMinor,
                currency,
              ).toString()
            : '',
      };
    }).toList(growable: false);
  }

  Future<List<Map<String, Object?>>> _fetchInvestmentHoldingsExport() async {
    final rows = await _db.customSelect(
      '''
      SELECT
        a.name AS account_name,
        c.name AS category_name,
        ast.ticker AS ticker,
        ast.name AS asset_name,
        ast.asset_class AS asset_class,
        alp.units_held AS units_held,
        COALESCE(ast.unit_label, '') AS unit_label,
        alp.total_cost_basis_minor AS total_cost_basis_minor,
        alp.realized_pl_minor AS realized_pl_minor,
        alp.total_dividends_minor AS total_dividends_minor,
        alp.currency AS position_currency,
        ast.currency AS asset_currency,
        ast.last_price AS latest_unit_price,
        alp.updated_at AS updated_at
      FROM asset_lots_or_positions alp
      INNER JOIN accounts a ON a.id = alp.account_id
      INNER JOIN categories c ON c.id = alp.category_id
      INNER JOIN assets ast ON ast.id = alp.asset_id
      ORDER BY alp.updated_at DESC
      ''',
    ).get();

    return rows.map((r) {
      final posCur = r.read<String>('position_currency');
      final costBasisMinor = r.read<int>('total_cost_basis_minor');
      final realizedPlMinor = r.read<int>('realized_pl_minor');
      final dividendsMinor = r.read<int>('total_dividends_minor');
      return {
        'account': r.read<String>('account_name'),
        'category': r.read<String>('category_name'),
        'ticker': r.read<String>('ticker'),
        'asset_name': r.read<String>('asset_name'),
        'asset_class': r.read<String>('asset_class'),
        'units_held': r.read<String>('units_held'),
        'unit_label': r.read<String>('unit_label'),
        'cost_basis': DecimalMath.minorUnitsToDecimal(
          costBasisMinor,
          posCur,
        ).toString(),
        'cost_basis_minor': costBasisMinor,
        'realized_pl': DecimalMath.minorUnitsToDecimal(
          realizedPlMinor,
          posCur,
        ).toString(),
        'realized_pl_minor': realizedPlMinor,
        'total_dividends': DecimalMath.minorUnitsToDecimal(
          dividendsMinor,
          posCur,
        ).toString(),
        'total_dividends_minor': dividendsMinor,
        'position_currency': posCur,
        'asset_currency': r.read<String>('asset_currency'),
        'latest_unit_price': r.read<String>('latest_unit_price'),
        'updated_at_utc': DateTime.fromMillisecondsSinceEpoch(
          r.read<int>('updated_at'),
          isUtc: true,
        ).toIso8601String(),
      };
    }).toList(growable: false);
  }

  Future<List<Map<String, Object?>>> _fetchInvestmentTradesExport() async {
    final rows = await _db.customSelect(
      '''
      SELECT
        atr.transaction_id AS transaction_id,
        atr.executed_at AS executed_at,
        atr.trade_type AS trade_type,
        a.name AS account_name,
        c.name AS category_name,
        ast.ticker AS ticker,
        ast.name AS asset_name,
        ast.asset_class AS asset_class,
        atr.units AS units,
        atr.unit_price AS unit_price,
        atr.gross_amount_minor AS gross_amount_minor,
        atr.fee_minor AS fee_minor,
        atr.net_cash_impact_minor AS net_cash_impact_minor,
        atr.cost_basis_delta_minor AS cost_basis_delta_minor,
        atr.realized_pl_minor AS realized_pl_minor,
        t.tx_currency AS currency,
        t.description AS description,
        COALESCE(t.note, '') AS transaction_note
      FROM asset_trade_records atr
      INNER JOIN transactions t ON t.id = atr.transaction_id
      INNER JOIN accounts a ON a.id = atr.account_id
      INNER JOIN categories c ON c.id = atr.category_id
      INNER JOIN assets ast ON ast.id = atr.asset_id
      ORDER BY atr.executed_at DESC
      ''',
    ).get();

    return rows.map((r) {
      final cur = r.read<String>('currency');
      final grossMinor = r.read<int>('gross_amount_minor');
      final feeMinor = r.read<int>('fee_minor');
      final netCashMinor = r.read<int>('net_cash_impact_minor');
      final costDeltaMinor = r.read<int>('cost_basis_delta_minor');
      final realizedMinor = r.read<int>('realized_pl_minor');
      return {
        'transaction_id': r.read<String>('transaction_id'),
        'executed_at_utc': DateTime.fromMillisecondsSinceEpoch(
          r.read<int>('executed_at'),
          isUtc: true,
        ).toIso8601String(),
        'trade_type': r.read<String>('trade_type'),
        'account': r.read<String>('account_name'),
        'category': r.read<String>('category_name'),
        'ticker': r.read<String>('ticker'),
        'asset_name': r.read<String>('asset_name'),
        'asset_class': r.read<String>('asset_class'),
        'units': r.read<String>('units'),
        'unit_price': r.read<String>('unit_price'),
        'gross_amount': DecimalMath.minorUnitsToDecimal(
          grossMinor,
          cur,
        ).toString(),
        'gross_amount_minor': grossMinor,
        'fee': DecimalMath.minorUnitsToDecimal(feeMinor, cur).toString(),
        'fee_minor': feeMinor,
        'net_cash_impact': DecimalMath.minorUnitsToDecimal(
          netCashMinor,
          cur,
        ).toString(),
        'net_cash_impact_minor': netCashMinor,
        'cost_basis_delta': DecimalMath.minorUnitsToDecimal(
          costDeltaMinor,
          cur,
        ).toString(),
        'cost_basis_delta_minor': costDeltaMinor,
        'realized_pl': DecimalMath.minorUnitsToDecimal(
          realizedMinor,
          cur,
        ).toString(),
        'realized_pl_minor': realizedMinor,
        'currency': cur,
        'description': r.read<String>('description'),
        'transaction_note': r.read<String>('transaction_note'),
      };
    }).toList(growable: false);
  }

  Future<String> exportLedgerCsv({
    required String destinationPath,
  }) async {
    final records = await _fetchLedgerExportEntries();
    final csvRows = <List<dynamic>>[
      [
        'transaction_id',
        'occurred_at_utc',
        'tx_type',
        'description',
        'transaction_note',
        'account',
        'category',
        'entry_role',
        'amount',
        'currency',
        'fx_rate_to_base',
        'base_currency',
        'memo',
        'asset_ticker',
        'asset_name',
        'asset_class',
        'trade_units',
        'unit_price',
        'trade_fee',
        'realized_pl',
      ],
      ...records.map(
        (r) => [
          r['transaction_id'],
          r['occurred_at_utc'],
          r['tx_type'],
          r['description'],
          r['transaction_note'],
          r['account'],
          r['category'],
          r['entry_role'],
          r['amount'],
          r['currency'],
          r['fx_rate_to_base'],
          r['base_currency'],
          r['memo'],
          r['asset_ticker'],
          r['asset_name'],
          r['asset_class'],
          r['trade_units'],
          r['unit_price'],
          r['trade_fee'],
          r['realized_pl'],
        ],
      ),
    ];

    final csvContent = const ListToCsvConverter().convert(csvRows);
    return _writeExportFile(destinationPath, csvContent);
  }

  Future<String> exportLedgerJson({
    required String destinationPath,
  }) async {
    final records = await _fetchLedgerExportEntries();
    final holdings = await _fetchInvestmentHoldingsExport();
    final trades = await _fetchInvestmentTradesExport();
    final payload = const JsonEncoder.withIndent('  ').convert({
      'exported_at_utc': DateTime.now().toUtc().toIso8601String(),
      'entries': records,
      'investment_holdings': holdings,
      'investment_trades': trades,
    });
    return _writeExportFile(destinationPath, payload);
  }

  Future<String> _writeExportFile(String destinationPath, String content) async {
    final file = File(destinationPath);
    if (!await file.parent.exists()) {
      await file.parent.create(recursive: true);
    }
    await file.writeAsString(content);
    return file.path;
  }
}
