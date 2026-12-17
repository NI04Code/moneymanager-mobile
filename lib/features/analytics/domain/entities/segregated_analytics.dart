import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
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

class WeekdaySpendItem {
  const WeekdaySpendItem({
    required this.weekday,
    required this.amountMinor,
    required this.sharePercent,
    required this.txCount,
  });

  /// ISO weekday: `1` (Mon) through `7` (Sun).
  final int weekday;
  final int amountMinor;
  final Decimal sharePercent;
  final int txCount;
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
    this.windowDays = 1,
    this.periodTopCategories = const [],
    this.weekdaySpend = const [],
    this.fundedToInvestmentMinor = 0,
    this.returnedFromInvestmentMinor = 0,
  });

  final String baseCurrency;
  final int totalInflowMinor;
  final int totalOutflowMinor;
  final int liquidDailyCashMinor;
  final List<MonthlyCashFlowBar> monthlySeries;
  final List<AllocationBreakdownItem> expenseBreakdown;
  final List<LiquidCashPoint> cashTrendSeries;
  final int windowDays;
  final List<AllocationBreakdownItem> periodTopCategories;
  final List<WeekdaySpendItem> weekdaySpend;
  final int fundedToInvestmentMinor;
  final int returnedFromInvestmentMinor;

  int get netCashFlowMinor => totalInflowMinor - totalOutflowMinor;

  Decimal get savingsRatePercent => totalInflowMinor > 0
      ? DecimalMath.computeReturnPercent(
          profitLossMinor: netCashFlowMinor,
          costBasisMinor: totalInflowMinor,
        )
      : Decimal.zero;

  int get avgDailyBurnMinor {
    if (windowDays <= 0 || totalOutflowMinor <= 0) return 0;
    return DecimalMath.roundHalfUpToInt(
      DecimalMath.rationalToDecimal(
        Decimal.fromInt(totalOutflowMinor) / Decimal.fromInt(windowDays),
      ),
    );
  }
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

class InvestmentIncomeBar {
  const InvestmentIncomeBar({
    required this.monthStart,
    required this.dividendsMinor,
    required this.realizedPlMinor,
    required this.feesPaidMinor,
  });

  final DateTime monthStart;
  final int dividendsMinor;
  final int realizedPlMinor;
  final int feesPaidMinor;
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
    this.totalFeesPaidMinor = 0,
    this.windowDividendsMinor = 0,
    this.windowRealizedPlMinor = 0,
    this.windowFeesPaidMinor = 0,
    this.accountAllocation = const [],
    this.currencyAllocation = const [],
    this.assetClassAllocation = const [],
    this.incomeSeries = const [],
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
  final int totalFeesPaidMinor;
  final int windowDividendsMinor;
  final int windowRealizedPlMinor;
  final int windowFeesPaidMinor;
  final List<AllocationBreakdownItem> accountAllocation;
  final List<AllocationBreakdownItem> currencyAllocation;
  final List<AllocationBreakdownItem> assetClassAllocation;
  final List<InvestmentIncomeBar> incomeSeries;

  int get organicGainMinor =>
      unrealizedPlMinor + realizedPlMinor + totalDividendsMinor;

  int get assetsMarketValueMinor =>
      totalMarketValueMinor - totalBuyingPowerMinor;

  Decimal get deployedPercent => totalMarketValueMinor > 0
      ? DecimalMath.computeReturnPercent(
          profitLossMinor: assetsMarketValueMinor,
          costBasisMinor: totalMarketValueMinor,
        )
      : Decimal.zero;

  Decimal get allInReturnPercent => DecimalMath.computeReturnPercent(
        profitLossMinor: organicGainMinor,
        costBasisMinor: totalCostBasisMinor,
      );

  Decimal get trailingDividendYieldPercent => DecimalMath.computeReturnPercent(
        profitLossMinor: totalDividendsMinor,
        costBasisMinor: totalCostBasisMinor,
      );
}
