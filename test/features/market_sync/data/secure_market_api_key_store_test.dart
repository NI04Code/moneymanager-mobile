import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/secure_market_api_key_store.dart';
import 'package:moneymanager_mobile/features/market_sync/data/repositories/market_cache_repository_impl.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

class _InMemorySecureDriver implements SecureKeyValueDriver {
  final Map<String, String> values = {};

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

void main() {
  late AppDatabase db;
  late MarketCacheRepositoryImpl cacheRepo;
  late _InMemorySecureDriver driver;
  late SecureMarketApiKeyStore store;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    cacheRepo = MarketCacheRepositoryImpl(db.marketCacheDao);
    driver = _InMemorySecureDriver();
    store = SecureMarketApiKeyStore(
      driver: driver,
      legacySettingsRepo: cacheRepo,
    );
    await db.select(db.appSettings).get();
  });

  tearDown(() async {
    await db.close();
  });

  test('writeKey trims, deletes on blank, and clears legacy SQLite copy',
      () async {
    await cacheRepo.setSetting(MarketApiSettingKeys.finnhubApiKey, 'old_plain');
    await store.writeKey(MarketApiSettingKeys.finnhubApiKey, '  fh_live_123  ');

    expect(driver.values[MarketApiSettingKeys.finnhubApiKey], 'fh_live_123');
    expect(await store.readKey(MarketApiSettingKeys.finnhubApiKey), 'fh_live_123');
    final sqliteVal =
        (await cacheRepo.getSetting(MarketApiSettingKeys.finnhubApiKey))
            .valueOrNull;
    expect(sqliteVal, '');

    await store.writeKey(MarketApiSettingKeys.finnhubApiKey, '   ');
    expect(driver.values.containsKey(MarketApiSettingKeys.finnhubApiKey), isFalse);
    expect(await store.readKey(MarketApiSettingKeys.finnhubApiKey), '');
  });

  test('readKey migrates legacy plaintext SQLite setting and clears SQLite',
      () async {
    await cacheRepo.setSetting(
      MarketApiSettingKeys.twelveDataApiKey,
      'td_legacy_key',
    );

    final loaded = await store.readKey(MarketApiSettingKeys.twelveDataApiKey);
    expect(loaded, 'td_legacy_key');
    expect(
      driver.values[MarketApiSettingKeys.twelveDataApiKey],
      'td_legacy_key',
    );
    final sqliteAfter =
        (await cacheRepo.getSetting(MarketApiSettingKeys.twelveDataApiKey))
            .valueOrNull;
    expect(sqliteAfter, '');
  });

  test('readAllKeys and writeAllKeys manage multiple keys cleanly', () async {
    await store.writeAllKeys({
      MarketApiSettingKeys.finnhubApiKey: 'fh_1',
      MarketApiSettingKeys.twelveDataApiKey: '',
      MarketApiSettingKeys.eodhdApiKey: 'eod_3',
    });

    final all = await store.readAllKeys([
      MarketApiSettingKeys.finnhubApiKey,
      MarketApiSettingKeys.twelveDataApiKey,
      MarketApiSettingKeys.eodhdApiKey,
    ]);
    expect(all, {
      MarketApiSettingKeys.finnhubApiKey: 'fh_1',
      MarketApiSettingKeys.twelveDataApiKey: '',
      MarketApiSettingKeys.eodhdApiKey: 'eod_3',
    });
  });
}
