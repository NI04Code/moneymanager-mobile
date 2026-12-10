import 'package:dio/dio.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/rate_limit_backoff.dart';
import 'package:moneymanager_mobile/core/network/server_time_interceptor.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/models/decimal_json_parser.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// Yahoo Finance unofficial chart endpoint client for IDX stocks (`.JK`),
/// US equities/ETFs, and commodities.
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
  ) async {
    final targets =
        assets.where((a) => a.priceSource == PriceSource.yahoo).toList();
    if (targets.isEmpty) {
      return const Success({});
    }

    final quotes = <String, PriceQuote>{};
    NetworkFailure? terminalFailure;

    for (final asset in targets) {
      if (_backoff.isCoolingDown) {
        terminalFailure = NetworkFailure(
          'Yahoo Finance rate-limit cooldown active until ${_backoff.cooldownUntil}',
          statusCode: 429,
          isRateLimited: true,
        );
        break;
      }

      final symbol = (asset.externalId?.trim().isNotEmpty ?? false)
          ? asset.externalId!.trim()
          : asset.ticker.trim();

      final result = await _backoff.run<Response<dynamic>>(
        () => _dio.get<dynamic>(
          '/v8/finance/chart/${Uri.encodeComponent(symbol)}',
          queryParameters: const {'interval': '1d', 'range': '1d'},
        ),
      );

      switch (result) {
        case Err(:final failure):
          if (failure.isRateLimited ||
              failure.statusCode == null ||
              (failure.statusCode ?? 0) >= 500) {
            terminalFailure = failure;
            // Stop early on rate limit or network outage; preserve partial quotes.
            if (failure.isRateLimited) {
              return quotes.isNotEmpty
                  ? Success(quotes)
                  : Err(failure);
            }
          }
          // Single-symbol 404/400 is skipped without aborting other symbols.
          continue;
        case Success(:final value):
          final parsed = _parseChartResponse(value.data, asset);
          if (parsed != null) {
            quotes[asset.id] = parsed;
          }
      }
    }

    if (quotes.isEmpty && terminalFailure != null) {
      return Err(terminalFailure);
    }
    return Success(quotes);
  }

  PriceQuote? _parseChartResponse(dynamic data, Asset asset) {
    if (data is! Map<String, dynamic>) return null;
    final chart = data['chart'];
    if (chart is! Map<String, dynamic>) return null;
    final results = chart['result'];
    if (results is! List || results.isEmpty) return null;
    final first = results.first;
    if (first is! Map<String, dynamic>) return null;
    final meta = first['meta'];
    if (meta is! Map<String, dynamic>) return null;

    final rawPrice = meta['regularMarketPrice'] ?? meta['chartPreviousClose'];
    final price = DecimalJsonParser.tryParse(rawPrice);
    if (price == null) return null;

    final rawCurrency = meta['currency'];
    final currency =
        (rawCurrency is String && rawCurrency.trim().isNotEmpty)
            ? rawCurrency.trim().toUpperCase()
            : asset.currency;

    final rawTime = meta['regularMarketTime'];
    final quotedAt = (rawTime is int)
        ? DateTime.fromMillisecondsSinceEpoch(rawTime * 1000, isUtc: true)
        : _now();

    return PriceQuote(
      assetId: asset.id,
      price: price,
      currency: currency,
      quotedAt: quotedAt,
    );
  }
}
