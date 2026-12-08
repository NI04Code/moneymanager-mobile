/// Period cash-flow totals converted into [baseCurrency] minor units.
class CashFlowSummary {
  const CashFlowSummary({
    required this.baseCurrency,
    required this.totalInflowMinor,
    required this.totalOutflowMinor,
  });

  final String baseCurrency;
  final int totalInflowMinor;
  final int totalOutflowMinor;

  int get netCashFlowMinor => totalInflowMinor - totalOutflowMinor;
}

/// Monthly Daily-workspace snapshot with cumulative carry-over liquidity
/// across prior months (`availableDailyCashMinor`), excluding neutral transfers.
class DailyCashFlowSummary {
  const DailyCashFlowSummary({
    required this.baseCurrency,
    required this.monthStart,
    required this.carriedOverMinor,
    required this.monthlyInflowMinor,
    required this.monthlyOutflowMinor,
    required this.availableDailyCashMinor,
  });

  final String baseCurrency;
  final DateTime monthStart;
  final int carriedOverMinor;
  final int monthlyInflowMinor;
  final int monthlyOutflowMinor;
  final int availableDailyCashMinor;

  int get netMonthlyCashFlowMinor => monthlyInflowMinor - monthlyOutflowMinor;
}
