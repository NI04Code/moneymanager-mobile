import 'package:decimal/decimal.dart';

/// Single monthly snapshot comparing net worth against net deposited capital.
class NetWorthSeriesPoint {
  const NetWorthSeriesPoint({
    required this.monthStart,
    required this.netWorthMinor,
    required this.depositedMinor,
  });

  final DateTime monthStart;
  final int netWorthMinor;
  final int depositedMinor;
}

/// Share of budget spend or portfolio value attributed to a bucket.
class AllocationBreakdownItem {
  const AllocationBreakdownItem({
    required this.id,
    required this.name,
    required this.amountMinor,
    required this.sharePercent,
    this.budgetCapMinor,
  });

  final String id;
  final String name;
  final int amountMinor;
  final Decimal sharePercent;
  final int? budgetCapMinor;
}

/// Pure-Dart analytics snapshot powering the Analytics & P&L view.
class AnalyticsSummary {
  const AnalyticsSummary({
    required this.baseCurrency,
    required this.totalInflowMinor,
    required this.totalOutflowMinor,
    required this.totalBudgetCapMinor,
    required this.expenseBreakdown,
    required this.netWorthSeries,
    required this.assetAllocation,
    required this.unrealizedPlMinor,
    required this.realizedPlMinor,
    required this.totalDividendsMinor,
  });

  final String baseCurrency;
  final int totalInflowMinor;
  final int totalOutflowMinor;
  final int totalBudgetCapMinor;
  final List<AllocationBreakdownItem> expenseBreakdown;
  final List<NetWorthSeriesPoint> netWorthSeries;
  final List<AllocationBreakdownItem> assetAllocation;
  final int unrealizedPlMinor;
  final int realizedPlMinor;
  final int totalDividendsMinor;

  int get netSavedMinor => totalInflowMinor - totalOutflowMinor;
  int get totalOrganicGainMinor => unrealizedPlMinor + realizedPlMinor + totalDividendsMinor;
}
