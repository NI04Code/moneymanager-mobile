import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/cloud_backup_repository.dart';

/// Platform key-value driver abstraction for tests vs `flutter_secure_storage`.
abstract interface class CloudKeyValueDriver {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureCloudKeyDriver implements CloudKeyValueDriver {
  FlutterSecureCloudKeyDriver([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Encrypted keystore (Android Keystore / iOS Keychain) holding the local
/// AES-256 SQLCipher key used for automatic and manual Google Drive backups.
class SecureCloudBackupKeyStore implements CloudBackupKeyStore {
  SecureCloudBackupKeyStore({CloudKeyValueDriver? driver})
      : _driver = driver ?? FlutterSecureCloudKeyDriver();

  static const String storageKey = 'moneymanager_cloud_backup_aes_key';

  final CloudKeyValueDriver _driver;

  @override
  Future<String?> readKey() async {
    try {
      final raw = (await _driver.read(storageKey) ?? '').trim();
      return raw.isEmpty ? null : raw;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await deleteKey();
      return;
    }
    await _driver.write(storageKey, trimmed);
  }

  @override
  Future<void> deleteKey() async {
    await _driver.delete(storageKey);
  }
}

/// Drift `app_settings`-backed [CloudBackupSettingsStore] scoped to `backup`
/// so `backup` has zero cross-feature coupling to `market_sync`.
class DbCloudBackupSettingsStore implements CloudBackupSettingsStore {
  DbCloudBackupSettingsStore(this._db);

  final AppDatabase _db;

  @override
  Future<String> getSetting(String key, {String defaultValue = ''}) async {
    final row = await (_db.select(_db.appSettings)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value ?? defaultValue;
  }

  @override
  Future<void> setSetting(String key, String value) async {
    await _db.into(_db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
  }

  @override
  Stream<String> watchSetting(String key, {String defaultValue = ''}) {
    final query = _db.select(_db.appSettings)..where((t) => t.key.equals(key));
    return query.watchSingleOrNull().map((row) => row?.value ?? defaultValue);
  }
}
