import 'package:dio/dio.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/rate_limit_backoff.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// Shared sequential per-asset fetch loop honoring [RateLimitBackoffExecutor]
/// cooldowns and preserving partial quotes on rate-limit or network errors.
Future<Result<Map<String, PriceQuote>, Failure>> runSequentialQuoteFetch({
  required List<Asset> targets,
  required String providerName,
  required RateLimitBackoffExecutor backoff,
  required Future<Response<dynamic>> Function(Asset asset) fetchAsset,
  required ({PriceQuote? quote, NetworkFailure? failure}) Function(
    dynamic data,
    Asset asset,
  ) parseResponse,
  bool Function(Asset asset)? shouldSkip,
}) async {
  if (targets.isEmpty) {
    return const Success({});
  }

  final quotes = <String, PriceQuote>{};
  NetworkFailure? terminalFailure;

  for (final asset in targets) {
    if (shouldSkip != null && shouldSkip(asset)) {
      continue;
    }

    if (backoff.isCoolingDown) {
      terminalFailure = NetworkFailure(
        '$providerName rate-limit cooldown active until ${backoff.cooldownUntil}',
        statusCode: 429,
        isRateLimited: true,
      );
      break;
    }

    final result = await backoff.run<Response<dynamic>>(
      () => fetchAsset(asset),
    );

    switch (result) {
      case Err(:final failure):
        if (failure.isRateLimited ||
            failure.statusCode == null ||
            (failure.statusCode ?? 0) >= 500) {
          terminalFailure = failure;
          if (failure.isRateLimited) {
            return quotes.isNotEmpty ? Success(quotes) : Err(failure);
          }
        }
        // Single-symbol 404/400/403 is skipped without aborting other symbols.
        continue;
      case Success(:final value):
        final parsed = parseResponse(value.data, asset);
        if (parsed.failure != null) {
          terminalFailure = parsed.failure;
          if (parsed.failure!.isRateLimited) {
            return quotes.isNotEmpty ? Success(quotes) : Err(parsed.failure!);
          }
          continue;
        }
        if (parsed.quote != null) {
          quotes[asset.id] = parsed.quote!;
        }
    }
  }

  if (quotes.isEmpty && terminalFailure != null) {
    return Err(terminalFailure);
  }
  return Success(quotes);
}
