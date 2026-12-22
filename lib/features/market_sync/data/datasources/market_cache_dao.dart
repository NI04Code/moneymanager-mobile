import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/app_settings_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/fx_rates_table.dart';

part 'market_cache_dao.g.dart';

@DriftAccessor(tables: [Assets, FxRates, Accounts, AppSettings])
class MarketCacheDao extends DatabaseAccessor<AppDatabase>
    with _$MarketCacheDaoMixin {
  MarketCacheDao(super.attachedDatabase);

  Stream<List<FxRateRow>> watchAllFxRates() {
    return (select(fxRates)
          ..orderBy([
            (t) => OrderingTerm.asc(t.baseCurrency),
            (t) => OrderingTerm.asc(t.quoteCurrency),
          ]))
        .watch();
  }

  Future<List<AssetRow>> fetchAllAssets() {
    return select(assets).get();
  }

  Future<DateTime?> getLastFxSyncAt() async {
    final row = await customSelect(
      'SELECT MAX(fetched_at) AS latest_fetched_at FROM fx_rates',
    ).getSingle();
    final millis = row.readNullable<int>('latest_fetched_at');
    return millis == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  }

  Future<String> getBaseCurrency() async {
    final setting = await (select(appSettings)
          ..where((t) => t.key.equals('base_currency')))
        .getSingleOrNull();
    return setting?.value ?? 'IDR';
  }

  Stream<String> watchBaseCurrency() {
    return watchSetting('base_currency', defaultValue: 'IDR');
  }

  Future<void> setBaseCurrency(String currency) {
    return setSetting('base_currency', currency.trim().toUpperCase());
  }

  Future<String> getSetting(String key, {String defaultValue = ''}) async {
    final setting = await (select(appSettings)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return setting?.value ?? defaultValue;
  }

  Stream<String> watchSetting(String key, {String defaultValue = ''}) {
    return (select(appSettings)..where((t) => t.key.equals(key)))
        .watchSingleOrNull()
        .map((row) => row?.value ?? defaultValue);
  }

  Future<void> setSetting(String key, String value) {
    return into(appSettings).insertOnConflictUpdate(
      AppSettingsCompanion.insert(
        key: key,
        value: value,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  Future<Set<String>> getActiveCurrencies() async {
    final rows = await customSelect(
      '''
      SELECT DISTINCT UPPER(currency) AS currency FROM accounts WHERE is_archived = 0
      UNION
      SELECT DISTINCT UPPER(currency) AS currency FROM assets
      ''',
    ).get();
    return rows.map((r) => r.read<String>('currency')).toSet();
  }

  Future<void> saveAssetPricesBatch(
    Map<String, ({Decimal price, DateTime timestamp, String? currency})> updates,
  ) {
    return transaction(() async {
      final now = DateTime.now().toUtc();
      for (final entry in updates.entries) {
        final ccy = entry.value.currency?.trim().toUpperCase();
        final validCcy = ccy != null && ccy.length >= 3 && ccy.length <= 6;
        await (update(assets)..where((t) => t.id.equals(entry.key))).write(
          AssetsCompanion(
            lastPrice: Value(entry.value.price),
            lastPriceAt: Value(entry.value.timestamp.toUtc()),
            currency: validCcy ? Value(ccy) : const Value.absent(),
            updatedAt: Value(now),
          ),
        );
      }
    });
  }

  Future<int> saveManualPricesBatch(
    Map<String, Decimal> assetIdToPrice, {
    required DateTime updatedAt,
  }) {
    return transaction(() async {
      var updatedCount = 0;
      for (final entry in assetIdToPrice.entries) {
        final affected =
            await (update(assets)..where((t) => t.id.equals(entry.key))).write(
          AssetsCompanion(
            lastPrice: Value(entry.value),
            lastPriceAt: Value(updatedAt),
            updatedAt: Value(updatedAt),
          ),
        );
        updatedCount += affected;
      }
      return updatedCount;
    });
  }

  Future<void> upsertFxRatesBatch({
    required String baseCurrency,
    required Map<String, Decimal> rates,
    required String source,
    required DateTime fetchedAt,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    return transaction(() async {
      for (final entry in rates.entries) {
        final normalizedQuote = entry.key.trim().toUpperCase();
        if (normalizedQuote == normalizedBase || entry.value <= Decimal.zero) {
          continue;
        }
        await into(fxRates).insertOnConflictUpdate(
          FxRatesCompanion.insert(
            baseCurrency: normalizedBase,
            quoteCurrency: normalizedQuote,
            rate: entry.value,
            source: source,
            fetchedAt: fetchedAt.toUtc(),
          ),
        );
      }
    });
  }
}
