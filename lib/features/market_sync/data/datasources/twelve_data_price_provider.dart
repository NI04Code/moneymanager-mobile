import 'package:decimal/decimal.dart';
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

/// Official Twelve Data `/price` client (Free Basic tier: 800 calls/day,
/// 8 calls/min; primarily US stocks, forex, and crypto).
class TwelveDataPriceProvider implements PriceProvider {
  TwelveDataPriceProvider({
    required Future<String> Function() apiKeyProvider,
    Dio? dio,
    RateLimitBackoffExecutor? backoff,
    DateTime Function()? nowProvider,
    void Function(DateTime serverUtc)? onServerTime,
  })  : _apiKeyProvider = apiKeyProvider,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://api.twelvedata.com',
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                headers: const {'Accept': 'application/json'},
              ),
            ),
        _backoff = backoff ?? RateLimitBackoffExecutor(),
        _now = nowProvider ?? (() => DateTime.now().toUtc()) {
    if (onServerTime != null) {
      _dio.interceptors.add(ServerTimeInterceptor(onServerTime));
    }
  }

  final Future<String> Function() _apiKeyProvider;
  final Dio _dio;
  final RateLimitBackoffExecutor _backoff;
  final DateTime Function() _now;

  @override
  PriceSource get source => PriceSource.twelveData;

  @override
  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  ) {
    final targets =
        assets.where((a) => a.priceSource == PriceSource.twelveData).toList();
    return fetchQuotes(targets);
  }

  /// Queries quotes for all [targets] without filtering [asset.priceSource].
  Future<Result<Map<String, PriceQuote>, Failure>> fetchQuotes(
    List<Asset> targets,
  ) async {
    final apiKey = (await _apiKeyProvider()).trim();
    if (apiKey.isEmpty || targets.isEmpty) {
      return const Success({});
    }

    return runSequentialQuoteFetch(
      targets: targets,
      providerName: 'Twelve Data',
      backoff: _backoff,
      shouldSkip: StockSymbolNormalizer.isIndonesianExchangeAsset,
      fetchAsset: (asset) => _dio.get<dynamic>(
        '/price',
        queryParameters: {
          'symbol': StockSymbolNormalizer.rawSymbol(asset),
          'apikey': apiKey,
        },
      ),
      parseResponse: _parsePriceResponse,
    );
  }

  ({PriceQuote? quote, NetworkFailure? failure}) _parsePriceResponse(
    dynamic data,
    Asset asset,
  ) {
    if (data is! Map<String, dynamic>) {
      return (quote: null, failure: null);
    }

    if (data['status'] == 'error') {
      final code = data['code'];
      if (code == 429) {
        return (
          quote: null,
          failure: NetworkFailure(
            data['message']?.toString() ?? 'Twelve Data rate limit reached.',
            statusCode: 429,
            isRateLimited: true,
          ),
        );
      }
      // Unsupported symbol or tier restriction (403/404) — allow fallback.
      return (quote: null, failure: null);
    }

    final price = DecimalJsonParser.tryParse(data['price']);
    if (price == null || price <= Decimal.zero) {
      return (quote: null, failure: null);
    }

    return (
      quote: PriceQuote(
        assetId: asset.id,
        price: price,
        currency: asset.currency.trim().toUpperCase(),
        quotedAt: _now(),
      ),
      failure: null,
    );
  }
}
