import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

/// Updates multiple manual/Reksadana NAV prices atomically in local SQLite.
class BatchManualPriceUpdateUseCase {
  const BatchManualPriceUpdateUseCase(this._cacheRepository);

  final MarketCacheRepository _cacheRepository;

  Future<Result<int, Failure>> execute(
    Map<String, Decimal> assetIdToPrice, {
    DateTime? updatedAt,
  }) async {
    if (assetIdToPrice.isEmpty) {
      return const Err(
        ValidationFailure('Provide at least one asset price to update.'),
      );
    }
    for (final entry in assetIdToPrice.entries) {
      if (entry.value < Decimal.zero) {
        return Err(
          ValidationFailure(
            'Price for asset "${entry.key}" cannot be negative.',
          ),
        );
      }
    }
    return _cacheRepository.saveBatchManualPrices(
      assetIdToPrice,
      updatedAt: updatedAt,
    );
  }
}
