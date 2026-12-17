import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

/// Aggregated financial metrics for a [Category] node and all of its recursive
/// descendants, converted into [baseCurrency] using cached local FX rates.
class CategoryRollup {
  const CategoryRollup({
    required this.category,
    required this.baseCurrency,
    required this.uninvestedCashMinor,
    required this.uninvestedCashByCurrency,
    required this.totalInvestedMinor,
    required this.currentPortfolioValueMinor,
    required this.unrealizedPlMinor,
    required this.unrealizedPlPercent,
    required this.realizedPlMinor,
    required this.totalDividendsMinor,
    this.spentThisMonthMinor = 0,
    this.effectiveMonthlyBudgetCapMinor,
    this.hasMissingFxRate = false,
    this.hasOpenPositions = false,
  });

  final Category category;
  final String baseCurrency;

  /// Cash allocated to this subtree not yet deployed into assets, in [baseCurrency].
  final int uninvestedCashMinor;

  /// Native currency cash breakdown before FX conversion.
  final Map<String, int> uninvestedCashByCurrency;

  /// Total cost basis of currently held units across all descendant holdings.
  final int totalInvestedMinor;

  /// Current market value (`SUM(units_held * last_price)`) converted to [baseCurrency].
  final int currentPortfolioValueMinor;

  /// `currentPortfolioValueMinor - totalInvestedMinor`.
  final int unrealizedPlMinor;

  /// `(unrealizedPlMinor / totalInvestedMinor) * 100`.
  final Decimal unrealizedPlPercent;

  /// Cumulative realized P/L locked in from historical sells in [baseCurrency].
  final int realizedPlMinor;

  /// Cumulative dividends/yields received in [baseCurrency].
  final int totalDividendsMinor;

  /// Outflows recorded in the current calendar month across this subtree in [baseCurrency].
  final int spentThisMonthMinor;

  /// Effective monthly budget cap in minor units (self cap or sum of child caps).
  final int? effectiveMonthlyBudgetCapMinor;

  /// True when at least one foreign-currency balance lacked a cached FX rate.
  final bool hasMissingFxRate;

  /// True when at least one descendant position holds units or cost basis.
  final bool hasOpenPositions;

  /// Total node net worth: uninvested cash + current market value of assets.
  int get totalValueMinor => uninvestedCashMinor + currentPortfolioValueMinor;

  /// Remaining budget for the month when a budget cap is set.
  int? get remainingMonthlyBudgetMinor => effectiveMonthlyBudgetCapMinor == null
      ? null
      : effectiveMonthlyBudgetCapMinor! - spentThisMonthMinor;
}
