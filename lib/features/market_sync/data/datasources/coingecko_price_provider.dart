import 'package:dio/dio.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/rate_limit_backoff.dart';
import 'package:moneymanager_mobile/core/network/server_time_interceptor.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/data/models/decimal_json_parser.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// CoinGecko free `/api/v3/simple/price` client for cryptocurrency assets.
class CoinGeckoPriceProvider implements PriceProvider {
  CoinGeckoPriceProvider({
    Dio? dio,
    RateLimitBackoffExecutor? backoff,
    DateTime Function()? nowProvider,
    void Function(DateTime serverUtc)? onServerTime,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://api.coingecko.com',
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

  final Dio _dio;
  final RateLimitBackoffExecutor _backoff;
  final DateTime Function() _now;

  static const Map<String, String> _commonTickerIds = {
    'BTC': 'bitcoin',
    'ETH': 'ethereum',
    'SOL': 'solana',
    'USDT': 'tether',
    'USDC': 'usd-coin',
    'BNB': 'binancecoin',
    'XRP': 'ripple',
    'ADA': 'cardano',
    'DOGE': 'dogecoin',
    'TON': 'the-open-network',
  };

  @override
  PriceSource get source => PriceSource.coingecko;

  @override
  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  ) async {
    final targets =
        assets.where((a) => a.priceSource == PriceSource.coingecko).toList();
    if (targets.isEmpty) {
      return const Success({});
    }

    final assetByCoinId = <String, List<Asset>>{};
    final vsCurrencies = <String>{};

    for (final asset in targets) {
      final coinId = _resolveCoinId(asset);
      assetByCoinId.putIfAbsent(coinId, () => []).add(asset);
      vsCurrencies.add(asset.currency.trim().toLowerCase());
    }

    final responseResult = await _backoff.run<Response<dynamic>>(
      () => _dio.get<dynamic>(
        '/api/v3/simple/price',
        queryParameters: {
          'ids': assetByCoinId.keys.join(','),
          'vs_currencies': vsCurrencies.join(','),
          'include_last_updated_at': 'true',
        },
      ),
    );

    return switch (responseResult) {
      Err(:final failure) => Err(failure),
      Success(:final value) => Success(_parseResponse(value.data, assetByCoinId)),
    };
  }

  String _resolveCoinId(Asset asset) {
    final ext = asset.externalId?.trim().toLowerCase();
    if (ext != null && ext.isNotEmpty) return ext;
    final tickerUpper = asset.ticker.trim().toUpperCase();
    return _commonTickerIds[tickerUpper] ?? tickerUpper.toLowerCase();
  }

  Map<String, PriceQuote> _parseResponse(
    dynamic data,
    Map<String, List<Asset>> assetByCoinId,
  ) {
    if (data is! Map<String, dynamic>) return const {};

    final quotes = <String, PriceQuote>{};
    final fallbackNow = _now();

    for (final entry in assetByCoinId.entries) {
      final coinPayload = data[entry.key];
      if (coinPayload is! Map<String, dynamic>) continue;

      final rawUpdated = coinPayload['last_updated_at'];
      final quotedAt = (rawUpdated is int)
          ? DateTime.fromMillisecondsSinceEpoch(rawUpdated * 1000, isUtc: true)
          : fallbackNow;

      for (final asset in entry.value) {
        final vsKey = asset.currency.trim().toLowerCase();
        final price = DecimalJsonParser.tryParse(coinPayload[vsKey]);
        if (price == null) continue;

        quotes[asset.id] = PriceQuote(
          assetId: asset.id,
          price: price,
          currency: asset.currency,
          quotedAt: quotedAt,
        );
      }
    }

    return quotes;
  }
}
