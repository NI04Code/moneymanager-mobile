import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/eodhd_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/finnhub_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/stock_symbol_normalizer.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/twelve_data_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/yahoo_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// Recommended hybrid stock price router implementing [PriceSource.yahoo]:
///
/// - **IDX / `IDR` stocks & ETFs:** tries [EodhdPriceProvider] first (when API
///   key configured), then falls back to [YahooPriceProvider] with auto-`.JK`
///   normalization (`AADI` -> `AADI.JK`).
/// - **US / non-IDX stocks:** tries [FinnhubPriceProvider] ->
///   [TwelveDataPriceProvider] -> [EodhdPriceProvider] (whichever have API keys
///   configured), then falls back to [YahooPriceProvider].
class HybridStockPriceProvider implements PriceProvider {
  HybridStockPriceProvider({
    required FinnhubPriceProvider finnhubProvider,
    required TwelveDataPriceProvider twelveDataProvider,
    required EodhdPriceProvider eodhdProvider,
    required YahooPriceProvider yahooProvider,
  })  : _finnhub = finnhubProvider,
        _twelveData = twelveDataProvider,
        _eodhd = eodhdProvider,
        _yahoo = yahooProvider;

  final FinnhubPriceProvider _finnhub;
  final TwelveDataPriceProvider _twelveData;
  final EodhdPriceProvider _eodhd;
  final YahooPriceProvider _yahoo;

  @override
  PriceSource get source => PriceSource.yahoo;

  @override
  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  ) async {
    final targets =
        assets.where((a) => a.priceSource == PriceSource.yahoo).toList();
    if (targets.isEmpty) {
      return const Success({});
    }

    final idxTargets = <Asset>[];
    final nonIdxTargets = <Asset>[];
    for (final a in targets) {
      if (StockSymbolNormalizer.isIndonesianExchangeAsset(a)) {
        idxTargets.add(a);
      } else {
        nonIdxTargets.add(a);
      }
    }

    final merged = <String, PriceQuote>{};
    Failure? firstFailure;

    Future<List<Asset>> runStep(
      List<Asset> pending,
      Future<Result<Map<String, PriceQuote>, Failure>> Function(List<Asset>) fn,
    ) async {
      if (pending.isEmpty) return const [];
      final res = await fn(pending);
      switch (res) {
        case Err(:final failure):
          firstFailure ??= failure;
          return pending;
        case Success(:final value):
          merged.addAll(value);
          return pending
              .where((a) => !merged.containsKey(a.id))
              .toList(growable: false);
      }
    }

    // 1) IDX pipeline: official EODHD (if keyed) -> Yahoo v8 (.JK) fallback.
    if (idxTargets.isNotEmpty) {
      var remainingIdx = await runStep(idxTargets, _eodhd.fetchQuotes);
      remainingIdx = await runStep(remainingIdx, _yahoo.fetchQuotes);
    }

    // 2) US / global pipeline: Finnhub -> Twelve Data -> EODHD -> Yahoo v8.
    if (nonIdxTargets.isNotEmpty) {
      var remainingGlobal = await runStep(nonIdxTargets, _finnhub.fetchQuotes);
      remainingGlobal =
          await runStep(remainingGlobal, _twelveData.fetchQuotes);
      remainingGlobal = await runStep(remainingGlobal, _eodhd.fetchQuotes);
      remainingGlobal = await runStep(remainingGlobal, _yahoo.fetchQuotes);
    }

    if (merged.isEmpty && firstFailure != null) {
      return Err(firstFailure!);
    }
    return Success(merged);
  }
}
