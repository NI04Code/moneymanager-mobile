import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/connectivity_monitor.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// Offline-first background market price and FX synchronization coordinator.
///
/// Always preserves existing cached SQLite values when offline, rate-limited
/// (HTTP 429), or encountering transient provider failures.
class PriceSyncService {
  PriceSyncService({
    required ConnectivityMonitor connectivityMonitor,
    required MarketCacheRepository cacheRepository,
    required List<PriceProvider> priceProviders,
    required FxProvider fxProvider,
    this.staleAfter = const Duration(minutes: 15),
    this.maxStocksPerAutoSync = 45,
    DateTime Function()? nowProvider,
  })  : _connectivity = connectivityMonitor,
        _cache = cacheRepository,
        _providersBySource = {
          for (final p in priceProviders) p.source: p,
        },
        _fxProvider = fxProvider,
        _now = nowProvider ?? (() => DateTime.now().toUtc());

  final ConnectivityMonitor _connectivity;
  final MarketCacheRepository _cache;
  final Map<PriceSource, PriceProvider> _providersBySource;
  final FxProvider _fxProvider;
  final Duration staleAfter;

  /// Caps automatic per-cycle stock calls below common free-tier per-minute
  /// limits (e.g. Finnhub 60/min) while rotating oldest-stale assets first.
  final int maxStocksPerAutoSync;
  final DateTime Function() _now;

  final StreamController<MarketSyncSummary> _statusController =
      StreamController<MarketSyncSummary>.broadcast();
  StreamSubscription<bool>? _connectivitySub;
  Future<MarketSyncSummary>? _inFlightSync;
  bool _inFlightForce = false;
  MarketSyncSummary _latestSummary =
      const MarketSyncSummary(state: MarketSyncState.idle);

  Stream<MarketSyncSummary> get statusStream => _statusController.stream;
  MarketSyncSummary get latestSummary => _latestSummary;

  /// Begins listening to OS connectivity changes and automatically triggers
  /// stale cache refreshes whenever the device comes online.
  void startConnectivityListener({bool syncImmediatelyIfOnline = true}) {
    _connectivitySub?.cancel();
    _connectivitySub = _connectivity.onConnectivityChanged.listen((online) {
      if (online) {
        unawaited(syncIfStale());
      } else {
        _emit(const MarketSyncSummary(state: MarketSyncState.offline));
      }
    });

    if (syncImmediatelyIfOnline) {
      unawaited(syncIfStale());
    }
  }

  /// Syncs only assets and FX rates whose cached values are older than
  /// [staleAfter], unless [force] is true. Concurrent callers coalesce onto
  /// the active sync so refreshes never overlap or jitter UI streams.
  Future<MarketSyncSummary> syncIfStale({bool force = false}) async {
    final active = _inFlightSync;
    if (active != null) {
      if (!force || _inFlightForce) {
        return active;
      }
      await active;
      if (_inFlightSync != null) {
        return _inFlightSync!;
      }
    }

    _inFlightForce = force;
    final future = _runSync(force: force);
    _inFlightSync = future;
    try {
      return await future;
    } finally {
      if (identical(_inFlightSync, future)) {
        _inFlightSync = null;
        _inFlightForce = false;
      }
    }
  }

  Future<MarketSyncSummary> _runSync({required bool force}) async {
    try {
      final online = await _connectivity.isOnline;
      if (!online) {
        final offlineSummary = MarketSyncSummary(
          state: MarketSyncState.offline,
          syncedAt: _latestSummary.syncedAt,
        );
        _emit(offlineSummary);
        return offlineSummary;
      }

      _emit(
        MarketSyncSummary(
          state: MarketSyncState.syncing,
          syncedAt: _latestSummary.syncedAt,
        ),
      );

      final now = _now();
      final failures = <Failure>[];
      var pricesUpdated = 0;
      var skippedManualCount = 0;
      var fxPairsUpdated = 0;

      // 1. Load sync metadata concurrently before firing network calls.
      late final Result<({List<Asset> syncCandidates, int manualCount}), Failure>
          assetsResult;
      late final Result<DateTime?, Failure> lastFxRes;
      late final Result<String, Failure> baseRes;
      late final Result<Set<String>, Failure> activeRes;
      await Future.wait([
        _cache
            .getAutoSyncAssets(maxAge: staleAfter, force: force, now: now)
            .then((v) => assetsResult = v),
        _cache.getLastFxSyncAt().then((v) => lastFxRes = v),
        _cache.getBaseCurrency().then((v) => baseRes = v),
        _cache.getActiveCurrencies().then((v) => activeRes = v),
      ]);

      final grouped = <PriceSource, List<Asset>>{};
      switch (assetsResult) {
        case Err(:final failure):
          failures.add(failure);
        case Success(:final value):
          skippedManualCount = value.manualCount;
          final candidates = _selectSyncWave(
            value.syncCandidates,
            force: force,
          );
          for (final asset in candidates) {
            grouped.putIfAbsent(asset.priceSource, () => []).add(asset);
          }
      }

      final lastFxAt = lastFxRes.valueOrNull;
      final baseCurrency = baseRes.valueOrNull ?? 'IDR';
      final activeCurrencies = activeRes.valueOrNull ?? <String>{};
      final quotesNeeded = activeCurrencies
          .map((c) => c.toUpperCase())
          .where((c) => c != baseCurrency.toUpperCase())
          .toSet();

      final cachedRatesList = await _cache.watchAllFxRates().first;
      final cachedTable = FxRateTable(
        cachedRatesList
            .map(
              (r) => (
                base: r.baseCurrency,
                quote: r.quoteCurrency,
                rate: r.rate,
              ),
            )
            .toList(growable: false),
      );

      var hasMissingPair = false;
      if (quotesNeeded.isNotEmpty) {
        hasMissingPair = quotesNeeded.any(
          (q) =>
              cachedTable.resolveRate(
                fromCurrency: baseCurrency,
                toCurrency: q,
              ) ==
              null,
        );
      }

      final isFxStale = force ||
          lastFxAt == null ||
          now.difference(lastFxAt) >= staleAfter ||
          hasMissingPair;

      // 2. Fetch all price provider groups and FX rates concurrently, then
      // persist in single batched commits to avoid cascading stream rebuilds.
      final mergedQuotes = <String, PriceQuote>{};
      Result<Map<String, Decimal>, Failure>? fxRes;

      final networkJobs = <Future<void>>[
        for (final entry in grouped.entries)
          if (_providersBySource[entry.key] != null)
            _providersBySource[entry.key]!
                .fetchLatestPrices(entry.value)
                .then((quoteResult) {
              switch (quoteResult) {
                case Err(:final failure):
                  failures.add(failure);
                case Success(:final value):
                  mergedQuotes.addAll(value);
              }
            }),
        if (isFxStale && quotesNeeded.isNotEmpty)
          _fxProvider
              .fetchRates(
                baseCurrency: baseCurrency,
                quoteCurrencies: quotesNeeded,
              )
              .then((res) => fxRes = res),
      ];
      if (networkJobs.isNotEmpty) {
        await Future.wait(networkJobs);
      }

      if (mergedQuotes.isNotEmpty) {
        final saveRes = await _cache.savePriceQuotes(mergedQuotes);
        switch (saveRes) {
          case Err(:final failure):
            failures.add(failure);
          case Success():
            pricesUpdated = mergedQuotes.length;
        }
      }

      final fetchedFxCurrencies = <String>{
        if (fxRes?.valueOrNull != null)
          ...fxRes!.valueOrNull!.keys.map((k) => k.toUpperCase()),
      };
      final newlyDiscoveredForeign = <String>{
        for (final q in mergedQuotes.values)
          if (q.currency.trim().length >= 3 &&
              q.currency.trim().toUpperCase() != baseCurrency.toUpperCase() &&
              !fetchedFxCurrencies.contains(q.currency.trim().toUpperCase()) &&
              cachedTable.resolveRate(
                    fromCurrency: baseCurrency,
                    toCurrency: q.currency.trim().toUpperCase(),
                  ) ==
                  null)
            q.currency.trim().toUpperCase(),
      };

      if (fxRes != null) {
        switch (fxRes!) {
          case Err(:final failure):
            failures.add(failure);
          case Success(:final value):
            if (value.isNotEmpty) {
              final saveFxRes = await _cache.saveFxRates(
                baseCurrency: baseCurrency,
                rates: value,
                source: FxRateSource.frankfurter,
                fetchedAt: now,
              );
              switch (saveFxRes) {
                case Err(:final failure):
                  failures.add(failure);
                case Success():
                  fxPairsUpdated += value.length;
              }
            }
        }
      }

      if (newlyDiscoveredForeign.isNotEmpty) {
        final extraFx = await _fxProvider.fetchRates(
          baseCurrency: baseCurrency,
          quoteCurrencies: newlyDiscoveredForeign,
        );
        switch (extraFx) {
          case Err(:final failure):
            failures.add(failure);
          case Success(:final value):
            if (value.isNotEmpty) {
              final saveExtra = await _cache.saveFxRates(
                baseCurrency: baseCurrency,
                rates: value,
                source: FxRateSource.frankfurter,
                fetchedAt: now,
              );
              switch (saveExtra) {
                case Err(:final failure):
                  failures.add(failure);
                case Success():
                  fxPairsUpdated += value.length;
              }
            }
        }
      }

      final summary = MarketSyncSummary(
        state: failures.isEmpty
            ? MarketSyncState.completed
            : MarketSyncState.partialFailure,
        pricesUpdated: pricesUpdated,
        fxPairsUpdated: fxPairsUpdated,
        skippedManualCount: skippedManualCount,
        failures: List.unmodifiable(failures),
        syncedAt: now,
      );
      _emit(summary);
      return summary;
    } catch (e) {
      // Offline-first guarantee: never propagate unexpected background sync crashes.
      final summary = MarketSyncSummary(
        state: MarketSyncState.partialFailure,
        failures: [NetworkFailure('Background sync error: $e', cause: e)],
        syncedAt: _latestSummary.syncedAt,
      );
      _emit(summary);
      return summary;
    }
  }

  void _emit(MarketSyncSummary summary) {
    _latestSummary = summary;
    if (!_statusController.isClosed) {
      _statusController.add(summary);
    }
  }

  /// Fetches a single live FX pair (`fromCurrency -> toCurrency`) from [FxProvider]
  /// and caches it locally in SQLite when online.
  Future<Result<Decimal, Failure>> fetchAndCacheFxRate({
    required String fromCurrency,
    required String toCurrency,
  }) async {
    final from = fromCurrency.trim().toUpperCase();
    final to = toCurrency.trim().toUpperCase();
    if (from.isEmpty || to.isEmpty) {
      return const Err(ValidationFailure('Currencies must not be empty.'));
    }
    if (from == to) {
      return Success(Decimal.one);
    }

    final online = await _connectivity.isOnline;
    if (!online) {
      return const Err(
        NetworkFailure('Device is offline. Cannot fetch live FX rate.'),
      );
    }

    final fxRes = await _fxProvider.fetchRates(
      baseCurrency: from,
      quoteCurrencies: {to},
    );
    switch (fxRes) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final value):
        final rate = value[to];
        if (rate == null || rate <= Decimal.zero) {
          return Err(
            NetworkFailure('Frankfurter did not return a rate for $from -> $to.'),
          );
        }
        await _cache.saveFxRates(
          baseCurrency: from,
          rates: {to: rate},
          source: FxRateSource.frankfurter,
          fetchedAt: _now(),
        );
        return Success(rate);
    }
  }

  List<Asset> _selectSyncWave(
    List<Asset> candidates, {
    required bool force,
  }) {
    if (force || maxStocksPerAutoSync <= 0) {
      return candidates;
    }

    // Non-stock assets (e.g. crypto via CoinGecko) are batched in a single call,
    // while sequential stock queries are capped per automatic wave.
    final selected = <Asset>[];
    var stockCount = 0;
    for (final asset in candidates) {
      if (asset.assetClass != AssetClass.stock) {
        selected.add(asset);
      } else if (stockCount < maxStocksPerAutoSync) {
        selected.add(asset);
        stockCount++;
      }
    }
    return selected;
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    await _statusController.close();
  }
}
