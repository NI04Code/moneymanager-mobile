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

/// Official Finnhub `/api/v1/quote` client (Free tier: 60 calls/min for US stocks).
///
/// Requires a user-provided Finnhub API token. Skips `.JK` / Indonesian exchange
/// symbols since Finnhub's free tier does not include IDX quotes.
class FinnhubPriceProvider implements PriceProvider {
  FinnhubPriceProvider({
    required Future<String> Function() apiKeyProvider,
    Dio? dio,
    RateLimitBackoffExecutor? backoff,
    DateTime Function()? nowProvider,
    void Function(DateTime serverUtc)? onServerTime,
  })  : _apiKeyProvider = apiKeyProvider,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://finnhub.io',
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
  PriceSource get source => PriceSource.finnhub;

  @override
  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  ) {
    final targets =
        assets.where((a) => a.priceSource == PriceSource.finnhub).toList();
    return fetchQuotes(targets);
  }

  /// Queries quotes for all eligible [targets] without filtering [asset.priceSource].
  Future<Result<Map<String, PriceQuote>, Failure>> fetchQuotes(
    List<Asset> targets,
  ) async {
    final apiKey = (await _apiKeyProvider()).trim();
    if (apiKey.isEmpty || targets.isEmpty) {
      return const Success({});
    }

    return runSequentialQuoteFetch(
      targets: targets,
      providerName: 'Finnhub',
      backoff: _backoff,
      shouldSkip: StockSymbolNormalizer.isIndonesianExchangeAsset,
      fetchAsset: (asset) => _dio.get<dynamic>(
        '/api/v1/quote',
        queryParameters: {
          'symbol': StockSymbolNormalizer.rawSymbol(asset),
          'token': apiKey,
        },
      ),
      parseResponse: _parseQuoteResponse,
    );
  }

  ({PriceQuote? quote, NetworkFailure? failure}) _parseQuoteResponse(
    dynamic data,
    Asset asset,
  ) {
    if (data is! Map<String, dynamic>) {
      return (quote: null, failure: null);
    }
    final price = DecimalJsonParser.tryParse(data['c']);
    if (price == null || price <= Decimal.zero) {
      return (quote: null, failure: null);
    }

    final rawTime = data['t'];
    final quotedAt = (rawTime is int && rawTime > 0)
        ? DateTime.fromMillisecondsSinceEpoch(rawTime * 1000, isUtc: true)
        : _now();

    final rawSymbol = StockSymbolNormalizer.rawSymbol(asset);
    final quoteCurrency =
        rawSymbol.contains('.') ? asset.currency.trim().toUpperCase() : 'USD';

    return (
      quote: PriceQuote(
        assetId: asset.id,
        price: price,
        currency: quoteCurrency,
        quotedAt: quotedAt,
      ),
      failure: null,
    );
  }
}
