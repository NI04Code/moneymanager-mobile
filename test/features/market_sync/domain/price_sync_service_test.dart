import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/connectivity_monitor.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/manual_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/repositories/market_cache_repository_impl.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/price_sync_service.dart';

class _MockYahooProvider extends Mock implements PriceProvider {}

class _MockFxProvider extends Mock implements FxProvider {}

class _FakeConnectivityMonitor implements ConnectivityMonitor {
  _FakeConnectivityMonitor(this._online);

  bool _online;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> get isOnline async => _online;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void setOnline(bool online) {
    _online = online;
    _controller.add(online);
  }

  Future<void> close() => _controller.close();
}

void main() {
  late AppDatabase db;
  late MarketCacheRepositoryImpl cacheRepo;
  late _MockYahooProvider yahooProvider;
  late _MockFxProvider fxProvider;
  late _FakeConnectivityMonitor connectivity;
  final now = DateTime.utc(2026, 12, 4, 12);

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    cacheRepo = MarketCacheRepositoryImpl(db.marketCacheDao);
    yahooProvider = _MockYahooProvider();
    fxProvider = _MockFxProvider();
    connectivity = _FakeConnectivityMonitor(false);

    when(() => yahooProvider.source).thenReturn(PriceSource.yahoo);
    await db.select(db.appSettings).get();
  });

  tearDown(() async {
    await connectivity.close();
    await db.close();
  });

  test('offline sync preserves cached SQLite prices and skips provider calls',
      () async {
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-bbca',
            ticker: 'BBCA.JK',
            name: 'Bank Central Asia',
            assetClass: 'stock',
            currency: 'IDR',
            priceSource: 'yahoo',
            lastPrice: Value(Decimal.fromInt(9800)),
            createdAt: now,
            updatedAt: now,
          ),
        );

    final service = PriceSyncService(
      connectivityMonitor: connectivity,
      cacheRepository: cacheRepo,
      priceProviders: [yahooProvider, const ManualPriceProvider()],
      fxProvider: fxProvider,
      nowProvider: () => now,
    );

    final summary = await service.syncIfStale();
    expect(summary.state, MarketSyncState.offline);
    verifyNever(() => yahooProvider.fetchLatestPrices(any()));

    final cached = await (db.select(db.assets)
          ..where((t) => t.id.equals('a-bbca')))
        .getSingle();
    expect(cached.lastPrice, Decimal.fromInt(9800));
    await service.dispose();
  });

  test(
      'online sync updates stale Yahoo assets + FX, skips manual & fresh assets, and preserves cache on HTTP 429',
      () async {
    // Accounts so active currencies include USD
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc-usd',
            name: 'Moomoo USD',
            accountType: 'investment',
            currency: 'USD',
            createdAt: now,
            updatedAt: now,
          ),
        );

    // 1) Stale Yahoo asset (20 mins old)
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-stale',
            ticker: 'BBCA.JK',
            name: 'BBCA',
            assetClass: 'stock',
            currency: 'IDR',
            priceSource: 'yahoo',
            lastPrice: Value(Decimal.fromInt(9500)),
            lastPriceAt: Value(now.subtract(const Duration(minutes: 20))),
            createdAt: now,
            updatedAt: now,
          ),
        );
    // 2) Fresh Yahoo asset (5 mins old)
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-fresh',
            ticker: 'NVDA',
            name: 'Nvidia',
            assetClass: 'stock',
            currency: 'USD',
            priceSource: 'yahoo',
            lastPrice: Value(Decimal.fromInt(140)),
            lastPriceAt: Value(now.subtract(const Duration(minutes: 5))),
            createdAt: now,
            updatedAt: now,
          ),
        );
    // 3) Manual mutual fund (must never be auto-synced)
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-manual',
            ticker: 'RD-SUCOR',
            name: 'Sucorinvest Equity',
            assetClass: 'mutual_fund',
            currency: 'IDR',
            priceSource: 'manual',
            lastPrice: Value(Decimal.parse('1452.3876')),
            createdAt: now,
            updatedAt: now,
          ),
        );

    when(() => yahooProvider.fetchLatestPrices(any())).thenAnswer(
      (_) async => Success({
        'a-stale': PriceQuote(
          assetId: 'a-stale',
          price: Decimal.fromInt(10100),
          currency: 'IDR',
          quotedAt: now,
        ),
      }),
    );
    when(
      () => fxProvider.fetchRates(
        baseCurrency: 'IDR',
        quoteCurrencies: {'USD'},
      ),
    ).thenAnswer(
      (_) async => const Err(
        NetworkFailure('Rate limited', statusCode: 429, isRateLimited: true),
      ),
    );

    final service = PriceSyncService(
      connectivityMonitor: connectivity,
      cacheRepository: cacheRepo,
      priceProviders: [yahooProvider, const ManualPriceProvider()],
      fxProvider: fxProvider,
      nowProvider: () => now,
    );

    connectivity.setOnline(true);
    final summary = await service.syncIfStale();

    // Yahoo updated 1 asset, skipped 1 manual asset, FX failed gracefully with 429.
    expect(summary.state, MarketSyncState.partialFailure);
    expect(summary.pricesUpdated, 1);
    expect(summary.skippedManualCount, 1);
    expect(summary.failures.length, 1);

    final capturedAssets = verify(
      () => yahooProvider.fetchLatestPrices(captureAny()),
    ).captured.single as List<Asset>;
    expect(capturedAssets.map((a) => a.id).toList(), ['a-stale']);

    final updatedStale = await (db.select(db.assets)
          ..where((t) => t.id.equals('a-stale')))
        .getSingle();
    expect(updatedStale.lastPrice, Decimal.fromInt(10100));

    final manualRow = await (db.select(db.assets)
          ..where((t) => t.id.equals('a-manual')))
        .getSingle();
    expect(manualRow.lastPrice, Decimal.parse('1452.3876'));

    await service.dispose();
  });

  test('fetchAndCacheFxRate fetches live pair and persists into fx_rates',
      () async {
    when(
      () => fxProvider.fetchRates(
        baseCurrency: 'USD',
        quoteCurrencies: {'IDR'},
      ),
    ).thenAnswer((_) async => Success({'IDR': Decimal.fromInt(15850)}));

    final service = PriceSyncService(
      connectivityMonitor: connectivity,
      cacheRepository: cacheRepo,
      priceProviders: [yahooProvider, const ManualPriceProvider()],
      fxProvider: fxProvider,
      nowProvider: () => now,
    );

    connectivity.setOnline(true);
    final res = await service.fetchAndCacheFxRate(
      fromCurrency: 'USD',
      toCurrency: 'IDR',
    );
    expect(res.valueOrNull, Decimal.fromInt(15850));

    final cachedRates = await db.select(db.fxRates).get();
    expect(cachedRates.length, 1);
    expect(cachedRates.single.baseCurrency, 'USD');
    expect(cachedRates.single.quoteCurrency, 'IDR');
    expect(cachedRates.single.rate, Decimal.fromInt(15850));

    await service.dispose();
  });

  test(
      'auto-sync prioritizes never-synced and oldest stocks and caps stock wave size',
      () async {
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-newer',
            ticker: 'MSFT',
            name: 'Microsoft',
            assetClass: 'stock',
            currency: 'USD',
            priceSource: 'yahoo',
            lastPriceAt: Value(now.subtract(const Duration(minutes: 20))),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-oldest',
            ticker: 'AAPL',
            name: 'Apple',
            assetClass: 'stock',
            currency: 'USD',
            priceSource: 'yahoo',
            lastPriceAt: Value(now.subtract(const Duration(hours: 2))),
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-never',
            ticker: 'NVDA',
            name: 'Nvidia',
            assetClass: 'stock',
            currency: 'USD',
            priceSource: 'yahoo',
            createdAt: now,
            updatedAt: now,
          ),
        );

    when(() => yahooProvider.fetchLatestPrices(any()))
        .thenAnswer((_) async => const Success({}));

    final service = PriceSyncService(
      connectivityMonitor: connectivity,
      cacheRepository: cacheRepo,
      priceProviders: [yahooProvider],
      fxProvider: fxProvider,
      maxStocksPerAutoSync: 2,
      nowProvider: () => now,
    );

    connectivity.setOnline(true);
    await service.syncIfStale();
    final autoCaptured = verify(
      () => yahooProvider.fetchLatestPrices(captureAny()),
    ).captured.single as List<Asset>;
    expect(autoCaptured.map((a) => a.id).toList(), ['a-never', 'a-oldest']);

    await service.syncIfStale(force: true);
    final forceCaptured = verify(
      () => yahooProvider.fetchLatestPrices(captureAny()),
    ).captured.single as List<Asset>;
    expect(
      forceCaptured.map((a) => a.id).toList(),
      ['a-never', 'a-oldest', 'a-newer'],
    );

    await service.dispose();
  });

  test('concurrent syncIfStale(force: true) calls coalesce into a single wave',
      () async {
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'a-spy',
            ticker: 'SPY',
            name: 'SPDR S&P 500 ETF',
            assetClass: 'etf',
            currency: 'USD',
            priceSource: 'yahoo',
            createdAt: now,
            updatedAt: now,
          ),
        );

    final gate = Completer<Result<Map<String, PriceQuote>, Failure>>();
    when(() => yahooProvider.fetchLatestPrices(any()))
        .thenAnswer((_) => gate.future);
    when(
      () => fxProvider.fetchRates(
        baseCurrency: 'IDR',
        quoteCurrencies: {'USD'},
      ),
    ).thenAnswer((_) async => Success({'USD': Decimal.parse('0.0000625')}));

    final service = PriceSyncService(
      connectivityMonitor: connectivity,
      cacheRepository: cacheRepo,
      priceProviders: [yahooProvider],
      fxProvider: fxProvider,
      nowProvider: () => now,
    );
    connectivity.setOnline(true);

    final f1 = service.syncIfStale(force: true);
    final f2 = service.syncIfStale(force: true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    verify(() => yahooProvider.fetchLatestPrices(any())).called(1);

    gate.complete(
      Success({
        'a-spy': PriceQuote(
          assetId: 'a-spy',
          price: Decimal.parse('719.14'),
          currency: 'USD',
          quotedAt: now,
        ),
      }),
    );

    final results = await Future.wait([f1, f2]);
    expect(results[0].pricesUpdated, 1);
    expect(results[1].pricesUpdated, 1);
    await service.dispose();
  });
}
