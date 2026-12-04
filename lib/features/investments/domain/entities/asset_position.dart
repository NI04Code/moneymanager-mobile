import 'package:decimal/decimal.dart';

/// Option A isolated asset holding uniquely scoped to
/// `(accountId, categoryId, assetId)`.
class AssetPosition {
  const AssetPosition({
    required this.id,
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.unitsHeld,
    required this.totalCostBasisMinor,
    required this.realizedPlMinor,
    required this.totalDividendsMinor,
    required this.currency,
    required this.updatedAt,
  });

  final String id;
  final String accountId;
  final String categoryId;
  final String assetId;
  final Decimal unitsHeld;
  final int totalCostBasisMinor;
  final int realizedPlMinor;
  final int totalDividendsMinor;
  final String currency;
  final DateTime updatedAt;
}
