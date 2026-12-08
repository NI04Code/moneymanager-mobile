import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';

class MonthlyCashFlowBar {
  const MonthlyCashFlowBar({
    required this.monthStart,
    required this.inflowMinor,
    required this.outflowMinor,
  });

  final DateTime monthStart;
  final int inflowMinor;
  final int outflowMinor;

  int get netMinor => inflowMinor - outflowMinor;
}

class LiquidCashPoint {
  const LiquidCashPoint({
    required this.monthStart,
    required this.balanceMinor,
  });

  final DateTime monthStart;
  final int balanceMinor;
}

class DailyAnalyticsSummary {
  const DailyAnalyticsSummary({
    required this.baseCurrency,
    required this.totalInflowMinor,
    required this.totalOutflowMinor,
    required this.liquidDailyCashMinor,
    required this.monthlySeries,
    required this.expenseBreakdown,
    required this.cashTrendSeries,
  });

  final String baseCurrency;
  final int totalInflowMinor;
  final int totalOutflowMinor;
  final int liquidDailyCashMinor;
  final List<MonthlyCashFlowBar> monthlySeries;
  final List<AllocationBreakdownItem> expenseBreakdown;
  final List<LiquidCashPoint> cashTrendSeries;

  int get netCashFlowMinor => totalInflowMinor - totalOutflowMinor;
}

class PortfolioSeriesPoint {
  const PortfolioSeriesPoint({
    required this.monthStart,
    required this.marketValueMinor,
    required this.netFundedMinor,
  });

  final DateTime monthStart;
  final int marketValueMinor;
  final int netFundedMinor;
}

class AssetPlItem {
  const AssetPlItem({
    required this.assetId,
    required this.ticker,
    required this.name,
    required this.currency,
    required this.marketValueMinor,
    required this.costBasisMinor,
    required this.unrealizedPlMinor,
    required this.realizedPlMinor,
    required this.dividendsMinor,
    required this.returnPercent,
  });

  final String assetId;
  final String ticker;
  final String name;
  final String currency;
  final int marketValueMinor;
  final int costBasisMinor;
  final int unrealizedPlMinor;
  final int realizedPlMinor;
  final int dividendsMinor;
  final Decimal returnPercent;
}

class InvestmentAnalyticsSummary {
  const InvestmentAnalyticsSummary({
    required this.baseCurrency,
    required this.totalMarketValueMinor,
    required this.totalNetFundedMinor,
    required this.totalBuyingPowerMinor,
    required this.totalCostBasisMinor,
    required this.unrealizedPlMinor,
    required this.realizedPlMinor,
    required this.totalDividendsMinor,
    required this.performanceSeries,
    required this.portfolioAllocation,
    required this.assetPlItems,
  });

  final String baseCurrency;
  final int totalMarketValueMinor;
  final int totalNetFundedMinor;
  final int totalBuyingPowerMinor;
  final int totalCostBasisMinor;
  final int unrealizedPlMinor;
  final int realizedPlMinor;
  final int totalDividendsMinor;
  final List<PortfolioSeriesPoint> performanceSeries;
  final List<AllocationBreakdownItem> portfolioAllocation;
  final List<AssetPlItem> assetPlItems;

  int get organicGainMinor =>
      unrealizedPlMinor + realizedPlMinor + totalDividendsMinor;
}
