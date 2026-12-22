import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqlite3/sqlite3.dart' as sq;

/// Storage driver abstraction for testing device database key management.
abstract interface class DatabaseKeyStorageDriver {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class FlutterSecureDbKeyDriver implements DatabaseKeyStorageDriver {
  FlutterSecureDbKeyDriver([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
}

/// Manages the per-device 256-bit SQLCipher encryption key stored in Android
/// Keystore / iOS Keychain and performs transparent one-time plaintext ->
/// SQLCipher migration for existing installations.
class LocalDatabaseKeyService {
  LocalDatabaseKeyService({
    DatabaseKeyStorageDriver? driver,
    Random? random,
  })  : _driver = driver ?? FlutterSecureDbKeyDriver(),
        _random = random ?? Random.secure();

  static const String secureKeyName = 'moneymanager_local_db_aes_key';
  static const List<int> _sqliteHeaderBytes = <int>[
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66, // "SQLite f"
    0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00, // "ormat 3\0"
  ];

  final DatabaseKeyStorageDriver _driver;
  final Random _random;

  /// Returns an existing 256-bit device DB key or generates and persists a
  /// new one in secure storage. Returns empty string only if platform keystore
  /// channels are unavailable (e.g. headless unit tests).
  Future<String> ensureDeviceDatabaseKey() async {
    try {
      final existing = (await _driver.read(secureKeyName) ?? '').trim();
      if (existing.isNotEmpty) return existing;

      final generated = generateHexKey256(random: _random);
      await _driver.write(secureKeyName, generated);
      return generated;
    } on MissingPluginException {
      return '';
    }
  }

  Future<String?> readExistingDatabaseKey() async {
    try {
      final existing = (await _driver.read(secureKeyName) ?? '').trim();
      return existing.isEmpty ? null : existing;
    } on MissingPluginException {
      return null;
    }
  }

  /// Generates a 64-character lowercase hex string (256 bits of entropy).
  static String generateHexKey256({Random? random}) {
    final rng = random ?? Random.secure();
    final bytes = List<int>.generate(32, (_) => rng.nextInt(256));
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  /// Checks whether [file] starts with the unencrypted SQLite v3 magic header.
  static Future<bool> isPlaintextSqliteFile(File file) async {
    if (!await file.exists()) return false;
    final len = await file.length();
    if (len < _sqliteHeaderBytes.length) return false;
    final raf = await file.open();
    try {
      final header = await raf.read(_sqliteHeaderBytes.length);
      if (header.length < _sqliteHeaderBytes.length) return false;
      for (var i = 0; i < _sqliteHeaderBytes.length; i++) {
        if (header[i] != _sqliteHeaderBytes[i]) return false;
      }
      return true;
    } finally {
      await raf.close();
    }
  }

  /// Returns true when the active SQLite binary includes SQLCipher (`sqlcipher_export`).
  static bool isSqlCipherAvailable(sq.Database db) {
    try {
      final rows = db.select(
        "SELECT count(*) AS cnt FROM pragma_function_list WHERE name = 'sqlcipher_export';",
      );
      return rows.isNotEmpty && ((rows.first['cnt'] as int?) ?? 0) > 0;
    } catch (_) {
      return false;
    }
  }

  /// In-place, crash-safe one-time migration of an existing unencrypted SQLite
  /// database at [dbPath] into an AES-256 SQLCipher database keyed by
  /// [encryptionKey].
  ///
  /// Returns `true` if a migration ran, `false` if [dbPath] does not exist,
  /// is already encrypted, [encryptionKey] is empty, or the current runtime's
  /// SQLite binary does not include SQLCipher.
  static Future<bool> migratePlaintextDatabaseIfNeeded({
    required String dbPath,
    required String encryptionKey,
  }) async {
    if (encryptionKey.trim().isEmpty) return false;
    final dbFile = File(dbPath);
    if (!await isPlaintextSqliteFile(dbFile)) return false;

    final encTmpPath = '$dbPath.enc_tmp';
    final plainBakPath = '$dbPath.plain_bak';
    final encTmpFile = File(encTmpPath);
    final plainBakFile = File(plainBakPath);
    if (await encTmpFile.exists()) await encTmpFile.delete();
    if (await plainBakFile.exists()) await plainBakFile.delete();

    final escapedKey = encryptionKey.replaceAll("'", "''");
    final escapedTmp = encTmpPath.replaceAll("'", "''");

    final plainDb = sq.sqlite3.open(dbPath);
    try {
      if (!isSqlCipherAvailable(plainDb)) {
        return false;
      }
      // Flush any outstanding WAL frames into the main DB before exporting.
      plainDb.execute('PRAGMA wal_checkpoint(TRUNCATE);');
      final uvRows = plainDb.select('PRAGMA user_version;');
      final userVersion =
          uvRows.isNotEmpty ? (uvRows.first['user_version'] as int? ?? 0) : 0;

      plainDb.execute(
        "ATTACH DATABASE '$escapedTmp' AS encrypted KEY '$escapedKey';",
      );
      try {
        plainDb.execute('PRAGMA encrypted.cipher_compatibility = 4;');
        plainDb.execute("SELECT sqlcipher_export('encrypted');");
        if (userVersion > 0) {
          plainDb.execute('PRAGMA encrypted.user_version = $userVersion;');
        }
      } finally {
        plainDb.execute('DETACH DATABASE encrypted;');
      }
    } catch (_) {
      if (await encTmpFile.exists()) await encTmpFile.delete();
      rethrow;
    } finally {
      plainDb.dispose();
    }

    // Verify encrypted temp DB opens cleanly with the device key before swapping.
    final verifyDb = sq.sqlite3.open(encTmpPath);
    try {
      verifyDb.execute("PRAGMA key = '$escapedKey';");
      verifyDb.execute('PRAGMA cipher_compatibility = 4;');
      verifyDb.select('SELECT count(*) FROM sqlite_master;');
    } finally {
      verifyDb.dispose();
    }

    for (final suffix in const ['-wal', '-shm', '-journal']) {
      final sidecar = File('$dbPath$suffix');
      if (await sidecar.exists()) {
        await sidecar.delete();
      }
    }

    await dbFile.rename(plainBakPath);
    try {
      await encTmpFile.rename(dbPath);
      if (await plainBakFile.exists()) {
        await plainBakFile.delete();
      }
    } catch (_) {
      if (await plainBakFile.exists() && !await dbFile.exists()) {
        await plainBakFile.rename(dbPath);
      }
      rethrow;
    }
    return true;
  }

  /// Helper useful for tests verifying SQLite header text.
  static String get sqliteHeaderMagic =>
      utf8.decode(_sqliteHeaderBytes.sublist(0, _sqliteHeaderBytes.length - 1));
}
