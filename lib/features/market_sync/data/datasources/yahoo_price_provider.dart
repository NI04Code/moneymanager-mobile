import 'package:dio/dio.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/rate_limit_backoff.dart';
import 'package:moneymanager_mobile/core/network/server_time_interceptor.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/stock_quote_fetch_helper.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/stock_symbol_normalizer.dart';
import 'package:moneymanager_mobile/features/market_sync/data/models/decimal_json_parser.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// Yahoo Finance unofficial chart endpoint client for IDX stocks (`.JK`),
/// US equities/ETFs, and commodities. Automatically appends `.JK` to bare `IDR`
/// stock/ETF tickers (e.g., `AADI` -> `AADI.JK`).
class YahooPriceProvider implements PriceProvider {
  YahooPriceProvider({
    Dio? dio,
    RateLimitBackoffExecutor? backoff,
    DateTime Function()? nowProvider,
    void Function(DateTime serverUtc)? onServerTime,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://query1.finance.yahoo.com',
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                headers: const {
                  'User-Agent': 'Mozilla/5.0 (compatible; MoneyManagerApp/1.0)',
                  'Accept': 'application/json',
                },
              ),
            ),
        _backoff = backoff ?? RateLimitBackoffExecutor(),
        _now = nowProvider ?? (() => DateTime.now().toUtc()) {
    if (onServerTime != null) {
      _dio.interceptors.add(ServerTimeInterceptor(onServerTime));
    }
  }

  final Dio _dio;
  final RateLimitBackoffExecutor _backoff;
  final DateTime Function() _now;

  @override
  PriceSource get source => PriceSource.yahoo;

  @override
  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  ) {
    final targets =
        assets.where((a) => a.priceSource == PriceSource.yahoo).toList();
    return fetchQuotes(targets);
  }

  /// Queries Yahoo chart quotes for all [targets].
  Future<Result<Map<String, PriceQuote>, Failure>> fetchQuotes(
    List<Asset> targets,
  ) {
    return runSequentialQuoteFetch(
      targets: targets,
      providerName: 'Yahoo Finance',
      backoff: _backoff,
      fetchAsset: (asset) {
        final symbol = StockSymbolNormalizer.resolveYahooSymbol(asset);
        return _dio.get<dynamic>(
          '/v8/finance/chart/${Uri.encodeComponent(symbol)}',
          queryParameters: const {'interval': '1d', 'range': '1d'},
        );
      },
      parseResponse: _parseChartResponse,
    );
  }

  ({PriceQuote? quote, NetworkFailure? failure}) _parseChartResponse(
    dynamic data,
    Asset asset,
  ) {
    if (data is! Map<String, dynamic>) return (quote: null, failure: null);
    final chart = data['chart'];
    if (chart is! Map<String, dynamic>) return (quote: null, failure: null);
    final results = chart['result'];
    if (results is! List || results.isEmpty) return (quote: null, failure: null);
    final first = results.first;
    if (first is! Map<String, dynamic>) return (quote: null, failure: null);
    final meta = first['meta'];
    if (meta is! Map<String, dynamic>) return (quote: null, failure: null);

    final rawPrice = meta['regularMarketPrice'] ?? meta['chartPreviousClose'];
    final price = DecimalJsonParser.tryParse(rawPrice);
    if (price == null) return (quote: null, failure: null);

    final rawCurrency = meta['currency'];
    final currency =
        (rawCurrency is String && rawCurrency.trim().isNotEmpty)
            ? rawCurrency.trim().toUpperCase()
            : asset.currency;

    final rawTime = meta['regularMarketTime'];
    final quotedAt = (rawTime is int)
        ? DateTime.fromMillisecondsSinceEpoch(rawTime * 1000, isUtc: true)
        : _now();

    return (
      quote: PriceQuote(
        assetId: asset.id,
        price: price,
        currency: currency,
        quotedAt: quotedAt,
      ),
      failure: null,
    );
  }
}
