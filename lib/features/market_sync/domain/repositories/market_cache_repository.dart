import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// Local `app_settings` keys storing optional user-configured official stock API keys.
abstract final class MarketApiSettingKeys {
  static const String finnhubApiKey = 'market_api_key_finnhub';
  static const String twelveDataApiKey = 'market_api_key_twelve_data';
  static const String eodhdApiKey = 'market_api_key_eodhd';
}

/// Local SQLite cache contract for asset prices and FX conversion rates.
abstract interface class MarketCacheRepository {
  Stream<List<FxRate>> watchAllFxRates();

  /// Returns assets eligible for background auto-sync (`priceSource != manual`
  /// and `isManualOverride == false`) that are older than [maxAge] (or all
  /// auto-syncable assets when [force] is true).
  Future<Result<({List<Asset> syncCandidates, int manualCount}), Failure>>
      getAutoSyncAssets({
    required Duration maxAge,
    bool force = false,
    DateTime? now,
  });

  Future<Result<DateTime?, Failure>> getLastFxSyncAt();

  Future<Result<String, Failure>> getBaseCurrency();

  Stream<String> watchBaseCurrency();

  Future<Result<void, Failure>> setBaseCurrency(String currency);

  Future<Result<String, Failure>> getSetting(
    String key, {
    String defaultValue = '',
  });

  Stream<String> watchSetting(String key, {String defaultValue = ''});

  Future<Result<void, Failure>> setSetting(String key, String value);

  Future<Result<Set<String>, Failure>> getActiveCurrencies();

  Future<Result<void, Failure>> savePriceQuotes(
    Map<String, PriceQuote> quotes,
  );

  /// Atomically saves batch manual NAV/price updates (e.g., Reksadana).
  Future<Result<int, Failure>> saveBatchManualPrices(
    Map<String, Decimal> assetIdToPrice, {
    DateTime? updatedAt,
  });

  Future<Result<void, Failure>> saveFxRates({
    required String baseCurrency,
    required Map<String, Decimal> rates,
    required FxRateSource source,
    DateTime? fetchedAt,
  });
}
