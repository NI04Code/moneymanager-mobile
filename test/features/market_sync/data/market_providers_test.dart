import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/network/rate_limit_backoff.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/coingecko_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/frankfurter_fx_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/manual_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/yahoo_price_provider.dart';

class MockDio extends Mock implements Dio {}

void main() {
  late MockDio dio;
  final now = DateTime.utc(2026, 12, 4, 12);

  setUp(() {
    dio = MockDio();
  });

  Asset makeAsset({
    required String id,
    required String ticker,
    required AssetClass assetClass,
    required String currency,
    required PriceSource source,
    String? externalId,
  }) {
    return Asset(
      id: id,
      ticker: ticker,
      name: ticker,
      assetClass: assetClass,
      currency: currency,
      priceSource: source,
      externalId: externalId,
      lastPrice: Decimal.zero,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('YahooPriceProvider parses IDX and US stock chart responses into Decimal',
      () async {
    final provider = YahooPriceProvider(
      dio: dio,
      backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
      nowProvider: () => now,
    );

    when(
      () => dio.get<dynamic>(
        '/v8/finance/chart/BBCA.JK',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/v8/finance/chart/BBCA.JK'),
        statusCode: 200,
        data: {
          'chart': {
            'result': [
              {
                'meta': {
                  'currency': 'IDR',
                  'regularMarketPrice': 10250.0,
                  'regularMarketTime': 1796385600,
                },
              }
            ],
          },
        },
      ),
    );

    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-bbca',
        ticker: 'BBCA.JK',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        source: PriceSource.yahoo,
      ),
    ]);

    expect(res.isSuccess, isTrue);
    final quote = res.valueOrNull!['a-bbca']!;
    expect(quote.price, Decimal.parse('10250'));
    expect(quote.currency, 'IDR');
  });

  test('YahooPriceProvider enters cooldown on HTTP 429 without crashing',
      () async {
    final backoff = RateLimitBackoffExecutor(
      maxAttempts: 2,
      sleep: (_) async {},
      nowProvider: () => now,
    );
    final provider = YahooPriceProvider(dio: dio, backoff: backoff);

    when(
      () => dio.get<dynamic>(
        any(),
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/v8/finance/chart/NVDA'),
        response: Response(
          requestOptions: RequestOptions(path: '/v8/finance/chart/NVDA'),
          statusCode: 429,
        ),
        type: DioExceptionType.badResponse,
      ),
    );

    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-nvda',
        ticker: 'NVDA',
        assetClass: AssetClass.stock,
        currency: 'USD',
        source: PriceSource.yahoo,
      ),
    ]);

    expect(res.failureOrNull, isA<NetworkFailure>());
    expect((res.failureOrNull! as NetworkFailure).isRateLimited, isTrue);
    expect(backoff.isCoolingDown, isTrue);
  });

  test('CoinGeckoPriceProvider batches crypto queries in one request', () async {
    final provider = CoinGeckoPriceProvider(
      dio: dio,
      backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
      nowProvider: () => now,
    );

    when(
      () => dio.get<dynamic>(
        '/api/v3/simple/price',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/v3/simple/price'),
        statusCode: 200,
        data: {
          'bitcoin': {'usd': 97543.21, 'last_updated_at': 1796385600},
          'ethereum': {'idr': 52000000, 'last_updated_at': 1796385600},
        },
      ),
    );

    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-btc',
        ticker: 'BTC',
        assetClass: AssetClass.crypto,
        currency: 'USD',
        source: PriceSource.coingecko,
      ),
      makeAsset(
        id: 'a-eth',
        ticker: 'ETH',
        assetClass: AssetClass.crypto,
        currency: 'IDR',
        source: PriceSource.coingecko,
      ),
    ]);

    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull!['a-btc']!.price, Decimal.parse('97543.21'));
    expect(res.valueOrNull!['a-eth']!.price, Decimal.fromInt(52000000));
    verify(
      () => dio.get<dynamic>(
        '/api/v3/simple/price',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).called(1);
  });

  test('FrankfurterFxProvider parses FX rates into Decimal', () async {
    final provider = FrankfurterFxProvider(
      dio: dio,
      backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
    );

    when(
      () => dio.get<dynamic>(
        '/latest',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/latest'),
        statusCode: 200,
        data: {
          'base': 'IDR',
          'rates': {'USD': 0.0000625, 'SGD': 0.000084},
        },
      ),
    );

    final res = await provider.fetchRates(
      baseCurrency: 'IDR',
      quoteCurrencies: {'USD', 'SGD', 'IDR'},
    );

    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull!['USD'], Decimal.parse('0.0000625'));
    expect(res.valueOrNull!['SGD'], Decimal.parse('0.000084'));
  });

  test('ManualPriceProvider returns empty quotes without network calls',
      () async {
    const provider = ManualPriceProvider();
    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-rd',
        ticker: 'RD-SUCOR',
        assetClass: AssetClass.mutualFund,
        currency: 'IDR',
        source: PriceSource.manual,
      ),
    ]);
    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull, isEmpty);
  });
}
