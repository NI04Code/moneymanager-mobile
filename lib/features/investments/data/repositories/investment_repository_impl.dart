import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/investments/data/datasources/investment_dao.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_position.dart';
import 'package:moneymanager_mobile/features/investments/domain/repositories/investment_repository.dart';

class InvestmentRepositoryImpl implements InvestmentRepository {
  InvestmentRepositoryImpl(this._dao, this._ids);

  final InvestmentDao _dao;
  final IdGenerator _ids;

  @override
  Stream<List<Asset>> watchAllAssets() {
    return _dao
        .watchAllAssets()
        .map((rows) => rows.map(_mapAsset).toList(growable: false));
  }

  @override
  Future<Result<Asset?, Failure>> getAssetById(String id) async {
    try {
      final row = await _dao.getAssetById(id);
      return Success(row == null ? null : _mapAsset(row));
    } catch (e) {
      return Err(DatabaseFailure('Failed to load asset: $e', cause: e));
    }
  }

  @override
  Future<Result<Asset, Failure>> createAsset({
    required String ticker,
    required String name,
    required AssetClass assetClass,
    required String currency,
    required PriceSource priceSource,
    String? externalId,
    Decimal? initialPrice,
    bool isManualOverride = false,
  }) async {
    final normalizedTicker = ticker.trim().toUpperCase();
    final trimmedName = name.trim();
    final normalizedCurrency = currency.trim().toUpperCase();
    if (normalizedTicker.isEmpty || trimmedName.isEmpty) {
      return const Err(
        ValidationFailure('Asset ticker and name cannot be empty.'),
      );
    }
    if (initialPrice != null && initialPrice < Decimal.zero) {
      return const Err(
        ValidationFailure('Initial asset price cannot be negative.'),
      );
    }

    try {
      final existing = await _dao.getAssetByTicker(normalizedTicker);
      if (existing != null) {
        return Err(
          ValidationFailure(
            'Asset with ticker "$normalizedTicker" already exists.',
          ),
        );
      }

      final now = DateTime.now().toUtc();
      final id = _ids.nextId();
      await _dao.insertAsset(
        AssetsCompanion.insert(
          id: id,
          ticker: normalizedTicker,
          name: trimmedName,
          assetClass: assetClass.dbValue,
          currency: normalizedCurrency,
          priceSource: priceSource.dbValue,
          externalId: Value(externalId),
          lastPrice: Value(initialPrice ?? Decimal.zero),
          lastPriceAt: Value(initialPrice != null ? now : null),
          isManualOverride: Value(isManualOverride),
          createdAt: now,
          updatedAt: now,
        ),
      );
      final inserted = await _dao.getAssetById(id);
      return Success(_mapAsset(inserted!));
    } catch (e) {
      return Err(DatabaseFailure('Failed to create asset: $e', cause: e));
    }
  }

  @override
  Future<Result<Asset, Failure>> updateAsset({
    required String assetId,
    required String ticker,
    required String name,
  }) async {
    final normalizedTicker = ticker.trim().toUpperCase();
    final trimmedName = name.trim();
    if (normalizedTicker.isEmpty || trimmedName.isEmpty) {
      return const Err(
        ValidationFailure('Asset code and name cannot be empty.'),
      );
    }
    if (normalizedTicker.length > 32) {
      return const Err(
        ValidationFailure('Asset code must be 32 characters or fewer.'),
      );
    }
    if (trimmedName.length > 120) {
      return const Err(
        ValidationFailure('Asset name must be 120 characters or fewer.'),
      );
    }

    try {
      final current = await _dao.getAssetById(assetId);
      if (current == null) {
        return Err(NotFoundFailure('Asset "$assetId" not found.'));
      }

      final duplicate = await _dao.getAssetByTicker(normalizedTicker);
      if (duplicate != null && duplicate.id != assetId) {
        return Err(
          ValidationFailure(
            'Asset with code "$normalizedTicker" already exists.',
          ),
        );
      }

      final now = DateTime.now().toUtc();
      await _dao.updateAssetById(
        assetId,
        AssetsCompanion(
          ticker: Value(normalizedTicker),
          name: Value(trimmedName),
          updatedAt: Value(now),
        ),
      );
      final updated = await _dao.getAssetById(assetId);
      return Success(_mapAsset(updated!));
    } catch (e) {
      return Err(DatabaseFailure('Failed to update asset: $e', cause: e));
    }
  }

  @override
  Future<Result<Asset, Failure>> updateManualPrice({
    required String assetId,
    required Decimal price,
    DateTime? updatedAt,
  }) async {
    if (price < Decimal.zero) {
      return const Err(ValidationFailure('Asset price cannot be negative.'));
    }
    try {
      final now = (updatedAt ?? DateTime.now()).toUtc();
      final count = await _dao.updateAssetById(
        assetId,
        AssetsCompanion(
          lastPrice: Value(price),
          lastPriceAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      if (count == 0) {
        return Err(NotFoundFailure('Asset "$assetId" not found.'));
      }
      final updated = await _dao.getAssetById(assetId);
      return Success(_mapAsset(updated!));
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to update manual asset price: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<AssetPosition?, Failure>> getPosition({
    required String accountId,
    required String categoryId,
    required String assetId,
  }) async {
    try {
      final row = await _dao.getPosition(
        accountId: accountId,
        categoryId: categoryId,
        assetId: assetId,
      );
      return Success(row == null ? null : _mapPosition(row));
    } catch (e) {
      return Err(DatabaseFailure('Failed to load position: $e', cause: e));
    }
  }

  @override
  Stream<List<AssetHoldingSummary>> watchHoldingsInCategorySubtree(
    String categoryId, {
    required String baseCurrency,
    bool includeClosedPositions = false,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    return _dao.watchHoldingsChanges().asyncMap((_) async {
      final rawRows = await _dao.fetchHoldingsInCategorySubtree(
        categoryId: categoryId,
        includeClosedPositions: includeClosedPositions,
      );
      if (rawRows.isEmpty) return const [];

      final fxRows = await _dao.fetchAllFxRates();
      final fxTable = FxRateTable(
        fxRows
            .map(
              (r) => (
                base: r.baseCurrency,
                quote: r.quoteCurrency,
                rate: r.rate,
              ),
            )
            .toList(growable: false),
      );

      return rawRows.map((row) {
        final pos = _mapPosition(row.position);
        final asset = _mapAsset(row.asset);
        var missingFx = false;

        final avgCostPerUnit = pos.unitsHeld > Decimal.zero
            ? DecimalMath.rationalToDecimal(
                DecimalMath.minorUnitsToDecimal(
                      pos.totalCostBasisMinor,
                      pos.currency,
                    ) /
                    pos.unitsHeld,
                scale: 8,
              )
            : Decimal.zero;

        // Current market value in position (account) currency
        var marketValuePosMinor = 0;
        if (pos.unitsHeld > Decimal.zero && asset.lastPrice > Decimal.zero) {
          final majorInAssetCurrency = pos.unitsHeld * asset.lastPrice;
          final assetToPosRate = fxTable.resolveRate(
            fromCurrency: asset.currency,
            toCurrency: pos.currency,
          );
          if (assetToPosRate == null) {
            missingFx = true;
          } else {
            marketValuePosMinor = DecimalMath.decimalToMinorUnits(
              majorInAssetCurrency * assetToPosRate,
              pos.currency,
            );
          }
        }

        final unrealizedPosMinor =
            marketValuePosMinor - pos.totalCostBasisMinor;
        final unrealizedPct = DecimalMath.computeReturnPercent(
          profitLossMinor: unrealizedPosMinor,
          costBasisMinor: pos.totalCostBasisMinor,
        );

        // Base-currency metrics
        var marketValueBaseMinor = 0;
        if (pos.unitsHeld > Decimal.zero && asset.lastPrice > Decimal.zero) {
          final majorInAssetCurrency = pos.unitsHeld * asset.lastPrice;
          final assetToBaseRate = fxTable.resolveRate(
            fromCurrency: asset.currency,
            toCurrency: normalizedBase,
          );
          if (assetToBaseRate == null) {
            missingFx = true;
          } else {
            marketValueBaseMinor = DecimalMath.decimalToMinorUnits(
              majorInAssetCurrency * assetToBaseRate,
              normalizedBase,
            );
          }
        }

        final costConv = fxTable.convertMinor(
          amountMinor: pos.totalCostBasisMinor,
          fromCurrency: pos.currency,
          toCurrency: normalizedBase,
        );
        final realizedConv = fxTable.convertMinor(
          amountMinor: pos.realizedPlMinor,
          fromCurrency: pos.currency,
          toCurrency: normalizedBase,
        );
        final divConv = fxTable.convertMinor(
          amountMinor: pos.totalDividendsMinor,
          fromCurrency: pos.currency,
          toCurrency: normalizedBase,
        );

        missingFx = missingFx ||
            costConv.missingRate ||
            realizedConv.missingRate ||
            divConv.missingRate;

        return AssetHoldingSummary(
          position: pos,
          asset: asset,
          accountName: row.accountName,
          categoryName: row.categoryName,
          uninvestedCashMinor: row.uninvestedCashMinor,
          averageCostPerUnit: avgCostPerUnit,
          currentMarketValueMinor: marketValuePosMinor,
          unrealizedPlMinor: unrealizedPosMinor,
          unrealizedPlPercent: unrealizedPct,
          baseCurrency: normalizedBase,
          currentMarketValueBaseMinor: marketValueBaseMinor,
          totalCostBasisBaseMinor: costConv.amountMinor,
          unrealizedPlBaseMinor: marketValueBaseMinor - costConv.amountMinor,
          realizedPlBaseMinor: realizedConv.amountMinor,
          totalDividendsBaseMinor: divConv.amountMinor,
          hasMissingFxRate: missingFx,
        );
      }).toList(growable: false);
    });
  }

  @override
  Stream<List<AssetTradeRecord>> watchTradesForPosition(String positionId) {
    return _dao.watchTradesForPosition(positionId).map(
          (rows) => rows
              .map(
                (r) => AssetTradeRecord(
                  id: r.id,
                  transactionId: r.transactionId,
                  positionId: r.positionId,
                  accountId: r.accountId,
                  categoryId: r.categoryId,
                  assetId: r.assetId,
                  tradeType: AssetTradeType.fromDb(r.tradeType),
                  units: r.units,
                  unitPrice: r.unitPrice,
                  grossAmountMinor: r.grossAmountMinor,
                  feeMinor: r.feeMinor,
                  netCashImpactMinor: r.netCashImpactMinor,
                  costBasisDeltaMinor: r.costBasisDeltaMinor,
                  realizedPlMinor: r.realizedPlMinor,
                  executedAt: r.executedAt,
                ),
              )
              .toList(growable: false),
        );
  }

  Asset _mapAsset(AssetRow row) {
    return Asset(
      id: row.id,
      ticker: row.ticker,
      name: row.name,
      assetClass: AssetClass.fromDb(row.assetClass),
      currency: row.currency,
      priceSource: PriceSource.fromDb(row.priceSource),
      externalId: row.externalId,
      lastPrice: row.lastPrice,
      lastPriceAt: row.lastPriceAt,
      isManualOverride: row.isManualOverride,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  AssetPosition _mapPosition(AssetPositionRow row) {
    return AssetPosition(
      id: row.id,
      accountId: row.accountId,
      categoryId: row.categoryId,
      assetId: row.assetId,
      unitsHeld: row.unitsHeld,
      totalCostBasisMinor: row.totalCostBasisMinor,
      realizedPlMinor: row.realizedPlMinor,
      totalDividendsMinor: row.totalDividendsMinor,
      currency: row.currency,
      updatedAt: row.updatedAt,
    );
  }
}
