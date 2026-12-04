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
