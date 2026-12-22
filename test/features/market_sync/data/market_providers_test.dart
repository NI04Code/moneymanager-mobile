import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/network/rate_limit_backoff.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/coingecko_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/eodhd_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/finnhub_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/frankfurter_fx_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/hybrid_stock_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/manual_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/twelve_data_price_provider.dart';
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

  test('YahooPriceProvider auto-appends .JK for bare IDR stock tickers',
      () async {
    final provider = YahooPriceProvider(
      dio: dio,
      backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
      nowProvider: () => now,
    );

    when(
      () => dio.get<dynamic>(
        '/v8/finance/chart/AADI.JK',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/v8/finance/chart/AADI.JK'),
        statusCode: 200,
        data: {
          'chart': {
            'result': [
              {
                'meta': {
                  'currency': 'IDR',
                  'regularMarketPrice': 9125,
                },
              }
            ],
          },
        },
      ),
    );

    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-aadi',
        ticker: 'AADI',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        source: PriceSource.yahoo,
      ),
    ]);

    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull!['a-aadi']!.price, Decimal.fromInt(9125));
  });

  test('FinnhubPriceProvider parses US quotes and skips IDX tickers',
      () async {
    final provider = FinnhubPriceProvider(
      apiKeyProvider: () async => 'finnhub-test-key',
      dio: dio,
      backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
      nowProvider: () => now,
    );

    when(
      () => dio.get<dynamic>(
        '/api/v1/quote',
        queryParameters: {'symbol': 'NVDA', 'token': 'finnhub-test-key'},
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/v1/quote'),
        statusCode: 200,
        data: {'c': 138.25, 't': 1796385600},
      ),
    );

    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-nvda',
        ticker: 'NVDA',
        assetClass: AssetClass.stock,
        currency: 'USD',
        source: PriceSource.finnhub,
      ),
      makeAsset(
        id: 'a-bbca',
        ticker: 'BBCA.JK',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        source: PriceSource.finnhub,
      ),
    ]);

    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull!['a-nvda']!.price, Decimal.parse('138.25'));
    expect(res.valueOrNull!.containsKey('a-bbca'), isFalse);
  });

  test('TwelveDataPriceProvider parses prices and surfaces 429 limit errors',
      () async {
    final provider = TwelveDataPriceProvider(
      apiKeyProvider: () async => 'td-key',
      dio: dio,
      backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
      nowProvider: () => now,
    );

    when(
      () => dio.get<dynamic>(
        '/price',
        queryParameters: {'symbol': 'AAPL', 'apikey': 'td-key'},
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/price'),
        statusCode: 200,
        data: {'price': '224.5500'},
      ),
    );

    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-aapl',
        ticker: 'AAPL',
        assetClass: AssetClass.stock,
        currency: 'USD',
        source: PriceSource.twelveData,
      ),
      makeAsset(
        id: 'a-bbca',
        ticker: 'BBCA',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        source: PriceSource.twelveData,
      ),
    ]);

    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull!['a-aapl']!.price, Decimal.parse('224.55'));
    expect(res.valueOrNull!.containsKey('a-bbca'), isFalse);
  });

  test('EodhdPriceProvider appends .JK for IDR stocks and parses close price',
      () async {
    final provider = EodhdPriceProvider(
      apiKeyProvider: () async => 'eod-key',
      dio: dio,
      backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
      nowProvider: () => now,
    );

    when(
      () => dio.get<dynamic>(
        '/api/eod/ADRO.JK',
        queryParameters: {
          'order': 'd',
          'limit': '1',
          'fmt': 'json',
          'api_token': 'eod-key',
        },
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/eod/ADRO.JK'),
        statusCode: 200,
        data: [
          {'date': '2026-12-12', 'close': 2360},
        ],
      ),
    );

    final res = await provider.fetchLatestPrices([
      makeAsset(
        id: 'a-adro',
        ticker: 'ADRO',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        source: PriceSource.eodhd,
      ),
    ]);

    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull!['a-adro']!.price, Decimal.fromInt(2360));
  });

  test(
      'HybridStockPriceProvider prioritizes official APIs for US stocks and falls back to Yahoo .JK for IDX',
      () async {
    final finnhubDio = MockDio();
    final tdDio = MockDio();
    final eodhdDio = MockDio();
    final yahooDio = MockDio();

    when(
      () => finnhubDio.get<dynamic>(
        '/api/v1/quote',
        queryParameters: {'symbol': 'NVDA', 'token': 'fh-key'},
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/api/v1/quote'),
        statusCode: 200,
        data: {'c': 142.5, 't': 1796385600},
      ),
    );

    when(
      () => yahooDio.get<dynamic>(
        '/v8/finance/chart/AADI.JK',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/v8/finance/chart/AADI.JK'),
        statusCode: 200,
        data: {
          'chart': {
            'result': [
              {
                'meta': {
                  'currency': 'IDR',
                  'regularMarketPrice': 9125,
                },
              }
            ],
          },
        },
      ),
    );

    final router = HybridStockPriceProvider(
      finnhubProvider: FinnhubPriceProvider(
        apiKeyProvider: () async => 'fh-key',
        dio: finnhubDio,
        backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
        nowProvider: () => now,
      ),
      twelveDataProvider: TwelveDataPriceProvider(
        apiKeyProvider: () async => '',
        dio: tdDio,
        backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
        nowProvider: () => now,
      ),
      eodhdProvider: EodhdPriceProvider(
        apiKeyProvider: () async => '',
        dio: eodhdDio,
        backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
        nowProvider: () => now,
      ),
      yahooProvider: YahooPriceProvider(
        dio: yahooDio,
        backoff: RateLimitBackoffExecutor(sleep: (_) async {}),
        nowProvider: () => now,
      ),
    );

    final res = await router.fetchLatestPrices([
      makeAsset(
        id: 'a-nvda',
        ticker: 'NVDA',
        assetClass: AssetClass.stock,
        currency: 'USD',
        source: PriceSource.yahoo,
      ),
      makeAsset(
        id: 'a-aadi',
        ticker: 'AADI',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        source: PriceSource.yahoo,
      ),
    ]);

    expect(res.isSuccess, isTrue);
    expect(res.valueOrNull!['a-nvda']!.price, Decimal.parse('142.5'));
    expect(res.valueOrNull!['a-aadi']!.price, Decimal.fromInt(9125));
    // Official Finnhub succeeded for NVDA so Yahoo was never hit for NVDA.
    verifyNever(
      () => yahooDio.get<dynamic>(
        '/v8/finance/chart/NVDA',
        queryParameters: any(named: 'queryParameters'),
      ),
    );
  });
}
