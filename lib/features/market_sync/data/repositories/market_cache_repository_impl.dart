import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/market_cache_dao.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

class MarketCacheRepositoryImpl implements MarketCacheRepository {
  MarketCacheRepositoryImpl(this._dao);

  final MarketCacheDao _dao;

  @override
  Stream<List<FxRate>> watchAllFxRates() {
    return _dao.watchAllFxRates().map(
          (rows) => rows
              .map(
                (r) => FxRate(
                  baseCurrency: r.baseCurrency,
                  quoteCurrency: r.quoteCurrency,
                  rate: r.rate,
                  source: FxRateSource.fromDb(r.source),
                  fetchedAt: r.fetchedAt,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<Result<({List<Asset> syncCandidates, int manualCount}), Failure>>
      getAutoSyncAssets({
    required Duration maxAge,
    bool force = false,
    DateTime? now,
  }) async {
    try {
      final refNow = (now ?? DateTime.now()).toUtc();
      final rows = await _dao.fetchAllAssets();
      final candidates = <Asset>[];
      var manualCount = 0;

      for (final row in rows) {
        final asset = _mapAsset(row);
        if (asset.priceSource == PriceSource.manual ||
            asset.isManualOverride ||
            asset.isPrincipalBased) {
          manualCount++;
          continue;
        }
        final lastAt = asset.lastPriceAt;
        final isStale =
            force || lastAt == null || refNow.difference(lastAt) >= maxAge;
        if (isStale) {
          candidates.add(asset);
        }
      }
      // Prioritize never-synced, then oldest-synced quotes so large portfolios
      // advance cleanly across sync cycles without starving tickers.
      candidates.sort((a, b) {
        final aAt = a.lastPriceAt;
        final bAt = b.lastPriceAt;
        if (aAt == null && bAt != null) return -1;
        if (aAt != null && bAt == null) return 1;
        if (aAt != null && bAt != null) {
          final cmp = aAt.compareTo(bAt);
          if (cmp != 0) return cmp;
        }
        return a.ticker.compareTo(b.ticker);
      });
      return Success((syncCandidates: candidates, manualCount: manualCount));
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to query auto-sync assets: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<DateTime?, Failure>> getLastFxSyncAt() async {
    try {
      return Success(await _dao.getLastFxSyncAt());
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to query last FX sync timestamp: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<String, Failure>> getBaseCurrency() async {
    try {
      return Success(await _dao.getBaseCurrency());
    } catch (e) {
      return Err(DatabaseFailure('Failed to read base currency: $e', cause: e));
    }
  }

  @override
  Stream<String> watchBaseCurrency() => _dao.watchBaseCurrency();

  @override
  Future<Result<void, Failure>> setBaseCurrency(String currency) async {
    final normalized = currency.trim().toUpperCase();
    if (normalized.length < 3) {
      return const Err(ValidationFailure('Currency must be a valid ISO code.'));
    }
    try {
      await _dao.setBaseCurrency(normalized);
      return const Success(null);
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to update base currency: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<String, Failure>> getSetting(
    String key, {
    String defaultValue = '',
  }) async {
    try {
      return Success(await _dao.getSetting(key, defaultValue: defaultValue));
    } catch (e) {
      return Err(DatabaseFailure('Failed to read setting "$key": $e', cause: e));
    }
  }

  @override
  Stream<String> watchSetting(String key, {String defaultValue = ''}) {
    return _dao.watchSetting(key, defaultValue: defaultValue);
  }

  @override
  Future<Result<void, Failure>> setSetting(String key, String value) async {
    try {
      await _dao.setSetting(key, value);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure('Failed to update setting "$key": $e', cause: e));
    }
  }

  @override
  Future<Result<Set<String>, Failure>> getActiveCurrencies() async {
    try {
      return Success(await _dao.getActiveCurrencies());
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to load active currencies: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> savePriceQuotes(
    Map<String, PriceQuote> quotes,
  ) async {
    try {
      await _dao.saveAssetPricesBatch({
        for (final entry in quotes.entries)
          entry.key: (
            price: entry.value.price,
            timestamp: entry.value.quotedAt,
            currency: entry.value.currency,
          ),
      });
      return const Success(null);
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to persist asset price quotes: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<int, Failure>> saveBatchManualPrices(
    Map<String, Decimal> assetIdToPrice, {
    DateTime? updatedAt,
  }) async {
    try {
      final count = await _dao.saveManualPricesBatch(
        assetIdToPrice,
        updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
      );
      return Success(count);
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to persist manual prices: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> saveFxRates({
    required String baseCurrency,
    required Map<String, Decimal> rates,
    required FxRateSource source,
    DateTime? fetchedAt,
  }) async {
    try {
      await _dao.upsertFxRatesBatch(
        baseCurrency: baseCurrency,
        rates: rates,
        source: source.dbValue,
        fetchedAt: (fetchedAt ?? DateTime.now()).toUtc(),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure('Failed to save FX rates: $e', cause: e));
    }
  }

  Asset _mapAsset(AssetRow row) {
    return Asset(
      id: row.id,
      ticker: row.ticker,
      name: row.name,
      assetClass: AssetClass.fromDb(row.assetClass),
      currency: row.currency,
      priceSource: PriceSource.fromDb(row.priceSource),
      externalId: row.externalId,
      lastPrice: row.lastPrice,
      lastPriceAt: row.lastPriceAt,
      isManualOverride: row.isManualOverride,
      unitLabel: row.unitLabel,
      interestRateBps: row.interestRateBps,
      maturityDate: row.maturityDate,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
