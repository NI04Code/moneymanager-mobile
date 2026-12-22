import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_position.dart';

/// Domain contract for investable instruments and Option A holdings queries.
abstract interface class InvestmentRepository {
  Stream<List<Asset>> watchAllAssets();

  Future<Result<Asset?, Failure>> getAssetById(String id);

  Stream<Map<String, AssetDeletionImpact>> watchAllDeletionImpacts();

  Future<Result<AssetDeletionImpact, Failure>> getDeletionImpact(String assetId);

  Future<Result<void, Failure>> deleteAsset(String assetId);

  Future<Result<Asset, Failure>> createAsset({
    required String ticker,
    required String name,
    required AssetClass assetClass,
    required String currency,
    required PriceSource priceSource,
    String? externalId,
    Decimal? initialPrice,
    bool isManualOverride = false,
    String? unitLabel,
    int? interestRateBps,
    DateTime? maturityDate,
  });

  Future<Result<Asset, Failure>> updateAsset({
    required String assetId,
    required String ticker,
    required String name,
    AssetClass? assetClass,
    String? currency,
    String? externalId,
    bool clearExternalId = false,
    String? unitLabel,
    int? interestRateBps,
    DateTime? maturityDate,
    bool clearUnitLabel = false,
    bool clearInterestRateBps = false,
    bool clearMaturityDate = false,
  });

  Future<Result<Asset, Failure>> updateManualPrice({
    required String assetId,
    required Decimal price,
    DateTime? updatedAt,
  });

  Future<Result<AssetPosition?, Failure>> getPosition({
    required String accountId,
    required String categoryId,
    required String assetId,
  });

  /// Watches all Option A holdings inside [categoryId] and all its recursive
  /// descendant subcategories.
  Stream<List<AssetHoldingSummary>> watchHoldingsInCategorySubtree(
    String categoryId, {
    required String baseCurrency,
    bool includeClosedPositions = false,
  });

  Stream<List<AssetTradeRecord>> watchTradesForPosition(String positionId);
}
