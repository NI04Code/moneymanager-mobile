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

/// Official EODHD End-of-Day `/api/eod/{symbol}` client (Free tier: 20 calls/day,
/// supports global exchanges including Indonesia Stock Exchange `.JK`).
class EodhdPriceProvider implements PriceProvider {
  EodhdPriceProvider({
    required Future<String> Function() apiKeyProvider,
    Dio? dio,
    RateLimitBackoffExecutor? backoff,
    DateTime Function()? nowProvider,
    void Function(DateTime serverUtc)? onServerTime,
  })  : _apiKeyProvider = apiKeyProvider,
        _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://eodhd.com',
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
  PriceSource get source => PriceSource.eodhd;

  @override
  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  ) {
    final targets =
        assets.where((a) => a.priceSource == PriceSource.eodhd).toList();
    return fetchQuotes(targets);
  }

  /// Queries latest End-of-Day closes for [targets] without filtering [asset.priceSource].
  Future<Result<Map<String, PriceQuote>, Failure>> fetchQuotes(
    List<Asset> targets,
  ) async {
    final apiKey = (await _apiKeyProvider()).trim();
    if (apiKey.isEmpty || targets.isEmpty) {
      return const Success({});
    }

    return runSequentialQuoteFetch(
      targets: targets,
      providerName: 'EODHD',
      backoff: _backoff,
      fetchAsset: (asset) {
        final symbol = StockSymbolNormalizer.resolveEodhdSymbol(asset);
        return _dio.get<dynamic>(
          '/api/eod/${Uri.encodeComponent(symbol)}',
          queryParameters: {
            'order': 'd',
            'limit': '1',
            'fmt': 'json',
            'api_token': apiKey,
          },
        );
      },
      parseResponse: _parseEodResponse,
    );
  }

  ({PriceQuote? quote, NetworkFailure? failure}) _parseEodResponse(
    dynamic data,
    Asset asset,
  ) {
    final Map<String, dynamic>? row;
    if (data is List && data.isNotEmpty && data.first is Map<String, dynamic>) {
      row = data.first as Map<String, dynamic>;
    } else if (data is Map<String, dynamic>) {
      row = data;
    } else {
      row = null;
    }
    if (row == null) return (quote: null, failure: null);

    final rawPrice = row['close'] ?? row['adjusted_close'];
    final price = DecimalJsonParser.tryParse(rawPrice);
    if (price == null || price <= Decimal.zero) {
      return (quote: null, failure: null);
    }

    final rawDate = row['date']?.toString();
    final parsedDate =
        rawDate == null ? null : DateTime.tryParse('${rawDate}T09:00:00Z');

    final symbol = StockSymbolNormalizer.resolveEodhdSymbol(asset);
    final quoteCurrency = symbol.endsWith('.JK')
        ? 'IDR'
        : (symbol.endsWith('.US')
            ? 'USD'
            : asset.currency.trim().toUpperCase());

    return (
      quote: PriceQuote(
        assetId: asset.id,
        price: price,
        currency: quoteCurrency,
        quotedAt: (parsedDate ?? _now()).toUtc(),
      ),
      failure: null,
    );
  }
}
