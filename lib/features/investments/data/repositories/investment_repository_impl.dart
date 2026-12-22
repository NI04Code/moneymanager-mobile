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
  Stream<Map<String, AssetDeletionImpact>> watchAllDeletionImpacts() {
    return _dao.watchAssetUsageChanges().asyncMap((_) async {
      final raw = await _dao.fetchAllAssetUsageCounts();
      return {
        for (final entry in raw.entries)
          entry.key: AssetDeletionImpact(
            assetId: entry.key,
            positionCount: entry.value.positions,
            tradeRecordCount: entry.value.trades,
            recurringStepCount: entry.value.recurring,
          ),
      };
    });
  }

  @override
  Future<Result<AssetDeletionImpact, Failure>> getDeletionImpact(
    String assetId,
  ) async {
    try {
      final existing = await _dao.getAssetById(assetId);
      if (existing == null) {
        return Err(NotFoundFailure('Asset "$assetId" not found.'));
      }
      final usage = await _dao.inspectAssetUsage(assetId);
      return Success(
        AssetDeletionImpact(
          assetId: assetId,
          positionCount: usage.positions,
          tradeRecordCount: usage.trades,
          recurringStepCount: usage.recurring,
        ),
      );
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to inspect asset usage: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> deleteAsset(String assetId) async {
    try {
      return await _dao.attachedDatabase.transaction(() async {
        final existing = await _dao.getAssetById(assetId);
        if (existing == null) {
          return Err(NotFoundFailure('Asset "$assetId" not found.'));
        }
        final usage = await _dao.inspectAssetUsage(assetId);
        final impact = AssetDeletionImpact(
          assetId: assetId,
          positionCount: usage.positions,
          tradeRecordCount: usage.trades,
          recurringStepCount: usage.recurring,
        );
        if (impact.isInUse) {
          return Err(
            ValidationFailure(
              'Cannot delete "${existing.ticker}" because it is already used by ${impact.describeUsage()}.',
            ),
          );
        }
        await _dao.deleteAssetById(assetId);
        return const Success(null);
      });
    } catch (e) {
      return Err(DatabaseFailure('Failed to delete asset: $e', cause: e));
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
    String? unitLabel,
    int? interestRateBps,
    DateTime? maturityDate,
  }) async {
    final normalizedTicker = ticker.trim().toUpperCase();
    final trimmedName = name.trim();
    final normalizedCurrency = currency.trim().toUpperCase();
    final trimmedUnitLabel = unitLabel?.trim();
    final cleanUnitLabel =
        trimmedUnitLabel == null || trimmedUnitLabel.isEmpty
            ? null
            : trimmedUnitLabel;
    if (normalizedTicker.isEmpty || trimmedName.isEmpty) {
      return const Err(
        ValidationFailure('Asset ticker and name cannot be empty.'),
      );
    }
    if (normalizedTicker.length > Asset.maxTickerLength) {
      return const Err(
        ValidationFailure(
          'Asset code must be ${Asset.maxTickerLength} characters or fewer.',
        ),
      );
    }
    if (initialPrice != null && initialPrice < Decimal.zero) {
      return const Err(
        ValidationFailure('Initial asset price cannot be negative.'),
      );
    }
    if (interestRateBps != null && interestRateBps < 0) {
      return const Err(
        ValidationFailure('Interest rate cannot be negative.'),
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
          unitLabel: Value(cleanUnitLabel),
          interestRateBps: Value(interestRateBps),
          maturityDate: Value(maturityDate?.toUtc()),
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
  }) async {
    final normalizedTicker = ticker.trim().toUpperCase();
    final trimmedName = name.trim();
    final normalizedCurrency = currency?.trim().toUpperCase();
    final trimmedExternalId = externalId?.trim();
    final cleanExternalId =
        trimmedExternalId == null || trimmedExternalId.isEmpty
            ? null
            : trimmedExternalId.toUpperCase();
    final trimmedUnitLabel = unitLabel?.trim();
    final cleanUnitLabel =
        trimmedUnitLabel == null || trimmedUnitLabel.isEmpty
            ? null
            : trimmedUnitLabel;
    if (normalizedTicker.isEmpty || trimmedName.isEmpty) {
      return const Err(
        ValidationFailure('Asset code and name cannot be empty.'),
      );
    }
    if (normalizedTicker.length > Asset.maxTickerLength) {
      return const Err(
        ValidationFailure(
          'Asset code must be ${Asset.maxTickerLength} characters or fewer.',
        ),
      );
    }
    if (trimmedName.length > 120) {
      return const Err(
        ValidationFailure('Asset name must be 120 characters or fewer.'),
      );
    }
    if (normalizedCurrency != null &&
        (normalizedCurrency.length < 3 || normalizedCurrency.length > 6)) {
      return const Err(
        ValidationFailure('Currency must be a valid 3–6 character ISO code.'),
      );
    }
    if (interestRateBps != null && interestRateBps < 0) {
      return const Err(
        ValidationFailure('Interest rate cannot be negative.'),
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

      final classChanged =
          assetClass != null && assetClass.dbValue != current.assetClass;
      final oldCurrency = current.currency.toUpperCase();
      final currencyChanged =
          normalizedCurrency != null && normalizedCurrency != oldCurrency;
      final tickerChanged = normalizedTicker != current.ticker.toUpperCase();
      final externalIdChanged = clearExternalId
          ? current.externalId != null
          : (cleanExternalId != null &&
              cleanExternalId != current.externalId?.toUpperCase());
      final effectiveManual = classChanged
          ? assetClass.isManualValuationByDefault
          : current.isManualOverride;
      final shouldResetStaleness = !effectiveManual &&
          (classChanged ||
              currencyChanged ||
              tickerChanged ||
              externalIdChanged);

      // Convert cached unit price across currencies rather than relabeling an
      // IDR price as USD (or vice versa); clear to 0 when FX is unavailable.
      Decimal? updatedLastPrice;
      if (normalizedCurrency != null &&
          normalizedCurrency != oldCurrency &&
          current.lastPrice > Decimal.zero) {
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
        final rate = fxTable.resolveRate(
          fromCurrency: oldCurrency,
          toCurrency: normalizedCurrency,
        );
        updatedLastPrice = rate == null
            ? Decimal.zero
            : (current.lastPrice * rate).round(scale: 8);
      } else if (!effectiveManual &&
          (tickerChanged || externalIdChanged) &&
          current.lastPrice > Decimal.zero) {
        updatedLastPrice = Decimal.zero;
      }

      final now = DateTime.now().toUtc();
      await _dao.updateAssetById(
        assetId,
        AssetsCompanion(
          ticker: Value(normalizedTicker),
          name: Value(trimmedName),
          assetClass:
              classChanged ? Value(assetClass.dbValue) : const Value.absent(),
          currency: currencyChanged
              ? Value(normalizedCurrency)
              : const Value.absent(),
          externalId: clearExternalId
              ? const Value(null)
              : (cleanExternalId != null
                  ? Value(cleanExternalId)
                  : const Value.absent()),
          priceSource: classChanged
              ? Value(assetClass.defaultPriceSource.dbValue)
              : const Value.absent(),
          isManualOverride: classChanged
              ? Value(assetClass.isManualValuationByDefault)
              : const Value.absent(),
          lastPrice: updatedLastPrice != null
              ? Value(updatedLastPrice)
              : const Value.absent(),
          lastPriceAt: shouldResetStaleness
              ? const Value(null)
              : const Value.absent(),
          unitLabel: clearUnitLabel
              ? const Value(null)
              : (cleanUnitLabel != null
                  ? Value(cleanUnitLabel)
                  : const Value.absent()),
          interestRateBps: clearInterestRateBps
              ? const Value(null)
              : (interestRateBps != null
                  ? Value(interestRateBps)
                  : const Value.absent()),
          maturityDate: clearMaturityDate
              ? const Value(null)
              : (maturityDate != null
                  ? Value(maturityDate.toUtc())
                  : const Value.absent()),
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
      unitLabel: row.unitLabel,
      interestRateBps: row.interestRateBps,
      maturityDate: row.maturityDate,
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
