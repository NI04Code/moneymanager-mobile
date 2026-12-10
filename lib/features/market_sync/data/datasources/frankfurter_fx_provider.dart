import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/rate_limit_backoff.dart';
import 'package:moneymanager_mobile/core/network/server_time_interceptor.dart';
import 'package:moneymanager_mobile/features/market_sync/data/models/decimal_json_parser.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// Frankfurter API (`api.frankfurter.app/latest`) client for FX conversion rates.
class FrankfurterFxProvider implements FxProvider {
  FrankfurterFxProvider({
    Dio? dio,
    RateLimitBackoffExecutor? backoff,
    void Function(DateTime serverUtc)? onServerTime,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://api.frankfurter.app',
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 8),
                headers: const {'Accept': 'application/json'},
              ),
            ),
        _backoff = backoff ?? RateLimitBackoffExecutor() {
    if (onServerTime != null) {
      _dio.interceptors.add(ServerTimeInterceptor(onServerTime));
    }
  }

  final Dio _dio;
  final RateLimitBackoffExecutor _backoff;

  @override
  Future<Result<Map<String, Decimal>, Failure>> fetchRates({
    required String baseCurrency,
    required Set<String> quoteCurrencies,
  }) async {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    final filteredQuotes = quoteCurrencies
        .map((q) => q.trim().toUpperCase())
        .where((q) => q.isNotEmpty && q != normalizedBase)
        .toSet();

    if (filteredQuotes.isEmpty) {
      return const Success({});
    }

    final responseResult = await _backoff.run<Response<dynamic>>(
      () => _dio.get<dynamic>(
        '/latest',
        queryParameters: {
          'from': normalizedBase,
          'to': filteredQuotes.join(','),
        },
      ),
    );

    return switch (responseResult) {
      Err(:final failure) => Err(failure),
      Success(:final value) => Success(_parseRates(value.data)),
    };
  }

  Map<String, Decimal> _parseRates(dynamic data) {
    if (data is! Map<String, dynamic>) return const {};
    final rawRates = data['rates'];
    if (rawRates is! Map<String, dynamic>) return const {};

    final parsed = <String, Decimal>{};
    for (final entry in rawRates.entries) {
      final rate = DecimalJsonParser.tryParse(entry.value);
      if (rate != null && rate > Decimal.zero) {
        parsed[entry.key.trim().toUpperCase()] = rate;
      }
    }
    return parsed;
  }
}
