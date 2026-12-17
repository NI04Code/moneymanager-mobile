import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_api_key_store.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

/// Platform abstraction over encrypted key-value storage so tests can swap
/// in an in-memory driver without platform channels.
abstract interface class SecureKeyValueDriver {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Default [SecureKeyValueDriver] backed by `flutter_secure_storage`
/// (Android Keystore / iOS Keychain).
class FlutterSecureStorageDriver implements SecureKeyValueDriver {
  FlutterSecureStorageDriver([FlutterSecureStorage? storage])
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

/// Encrypted local store for user-provided stock API keys with one-time
/// migration from legacy plaintext SQLite `app_settings`.
class SecureMarketApiKeyStore implements MarketApiKeyStore {
  SecureMarketApiKeyStore({
    SecureKeyValueDriver? driver,
    MarketCacheRepository? legacySettingsRepo,
  })  : _driver = driver ?? FlutterSecureStorageDriver(),
        _legacySettingsRepo = legacySettingsRepo;

  final SecureKeyValueDriver _driver;
  final MarketCacheRepository? _legacySettingsRepo;

  @override
  Future<String> readKey(String key) async {
    try {
      final stored = (await _driver.read(key) ?? '').trim();
      if (stored.isNotEmpty) {
        return stored;
      }
    } catch (_) {
      // Fall through cleanly if platform keystore read fails.
    }

    final legacyRepo = _legacySettingsRepo;
    if (legacyRepo == null) return '';

    final legacyRes = await legacyRepo.getSetting(key);
    final legacyValue = (legacyRes.valueOrNull ?? '').trim();
    if (legacyValue.isEmpty) return '';

    // Migrate legacy plaintext SQLite key into secure storage and purge SQLite copy.
    try {
      await _driver.write(key, legacyValue);
      await legacyRepo.setSetting(key, '');
    } catch (_) {
      // Keep reading legacy value if secure storage is temporarily unavailable.
    }
    return legacyValue;
  }

  @override
  Future<void> writeKey(String key, String value) async {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      await _driver.delete(key);
    } else {
      await _driver.write(key, normalized);
    }

    // Ensure no plaintext copy remains in SQLite app_settings.
    final legacyRepo = _legacySettingsRepo;
    if (legacyRepo != null) {
      await legacyRepo.setSetting(key, '');
    }
  }

  @override
  Future<Map<String, String>> readAllKeys(Iterable<String> keys) async {
    final uniqueKeys = keys.toList(growable: false);
    final values = await Future.wait(uniqueKeys.map(readKey));
    return {
      for (var i = 0; i < uniqueKeys.length; i++) uniqueKeys[i]: values[i],
    };
  }

  @override
  Future<void> writeAllKeys(Map<String, String> entries) async {
    await Future.wait(
      entries.entries.map((entry) => writeKey(entry.key, entry.value)),
    );
  }
}
