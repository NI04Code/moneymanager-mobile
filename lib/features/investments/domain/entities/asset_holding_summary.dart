import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_position.dart';

enum AssetTradeType {
  buy('buy'),
  sell('sell'),
  dividend('dividend');

  const AssetTradeType(this.dbValue);
  final String dbValue;

  static AssetTradeType fromDb(String value) {
    return AssetTradeType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown AssetTradeType: $value'),
    );
  }
}

class AssetTradeRecord {
  const AssetTradeRecord({
    required this.id,
    required this.transactionId,
    required this.positionId,
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.tradeType,
    required this.units,
    required this.unitPrice,
    required this.grossAmountMinor,
    required this.feeMinor,
    required this.netCashImpactMinor,
    required this.costBasisDeltaMinor,
    required this.realizedPlMinor,
    required this.executedAt,
  });

  final String id;
  final String transactionId;
  final String positionId;
  final String accountId;
  final String categoryId;
  final String assetId;
  final AssetTradeType tradeType;
  final Decimal units;
  final Decimal unitPrice;
  final int grossAmountMinor;
  final int feeMinor;
  final int netCashImpactMinor;
  final int costBasisDeltaMinor;
  final int realizedPlMinor;
  final DateTime executedAt;
}

/// Option A holding node for `(accountId, categoryId, assetId)` enriched with
/// live market valuation, cost basis, P/L, and bucket buying power.
class AssetHoldingSummary {
  const AssetHoldingSummary({
    required this.position,
    required this.asset,
    required this.accountName,
    required this.categoryName,
    required this.uninvestedCashMinor,
    required this.averageCostPerUnit,
    required this.currentMarketValueMinor,
    required this.unrealizedPlMinor,
    required this.unrealizedPlPercent,
    required this.baseCurrency,
    required this.currentMarketValueBaseMinor,
    required this.totalCostBasisBaseMinor,
    required this.unrealizedPlBaseMinor,
    required this.realizedPlBaseMinor,
    required this.totalDividendsBaseMinor,
    int? principalInvestedMinor,
    int? principalInvestedBaseMinor,
    this.hasMissingFxRate = false,
  })  : _principalInvestedMinor = principalInvestedMinor,
        _principalInvestedBaseMinor = principalInvestedBaseMinor;

  final AssetPosition position;
  final Asset asset;
  final String accountName;
  final String categoryName;

  /// Buying power cash in `(accountId, categoryId)` in account native currency.
  final int uninvestedCashMinor;

  /// Weighted-average cost per unit in account currency (`0` if `unitsHeld == 0`).
  final Decimal averageCostPerUnit;

  /// `unitsHeld * asset.lastPrice` converted to account currency minor units.
  final int currentMarketValueMinor;

  /// `currentMarketValueMinor - position.totalCostBasisMinor` in account currency.
  final int unrealizedPlMinor;
  final Decimal unrealizedPlPercent;

  // Base-currency metrics for portfolio rollups
  final String baseCurrency;
  final int currentMarketValueBaseMinor;
  final int totalCostBasisBaseMinor;
  final int unrealizedPlBaseMinor;
  final int realizedPlBaseMinor;
  final int totalDividendsBaseMinor;
  final int? _principalInvestedMinor;
  final int? _principalInvestedBaseMinor;
  final bool hasMissingFxRate;

  /// Ex-fee principal money invested in account native currency.
  int get investedPrincipalMinor =>
      _principalInvestedMinor ?? position.totalCostBasisMinor;

  /// Ex-fee principal money invested converted to [baseCurrency].
  int get investedPrincipalBaseMinor =>
      _principalInvestedBaseMinor ?? totalCostBasisBaseMinor;
}
