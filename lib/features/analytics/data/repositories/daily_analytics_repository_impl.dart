import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/analytics/data/datasources/segregated_analytics_dao.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/daily_analytics_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';

class DailyAnalyticsRepositoryImpl implements DailyAnalyticsRepository {
  DailyAnalyticsRepositoryImpl(this._dao);

  final SegregatedAnalyticsDao _dao;

  @override
  Stream<DailyAnalyticsSummary> watchDailyAnalytics({
    int? monthsBack = 6,
    required String baseCurrency,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    return _dao.watchDailyChanges().asyncMap((_) async {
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

      final movements = await _dao.fetchEntriesByAccountType('daily');
      final nowUtc = DateTime.now().toUtc();
      final endMonth = DateTime.utc(nowUtc.year, nowUtc.month, 1);
      final nextMonth = endMonth.month == 12
          ? DateTime.utc(endMonth.year + 1, 1, 1)
          : DateTime.utc(endMonth.year, endMonth.month + 1, 1);

      final months = SegregatedAnalyticsDao.buildMonthWindow(
        earliestOccurredAtMillis:
            movements.isEmpty ? null : movements.first.occurredAtMillis,
        monthsBack: monthsBack,
        endMonth: endMonth,
      );

      final windowStartMillis = months.first.millisecondsSinceEpoch;
      final monthlyBars = <DateTime, ({int inflow, int outflow})>{
        for (final m in months) m: (inflow: 0, outflow: 0),
      };
      final cashTrendSeries = <LiquidCashPoint>[];

      var idx = 0;
      var cumulativeCash = 0;
      var windowInflow = 0;
      var windowOutflow = 0;

      for (final m in months) {
        final mNext = m.month == 12
            ? DateTime.utc(m.year + 1, 1, 1)
            : DateTime.utc(m.year, m.month + 1, 1);
        final cutoff = mNext.millisecondsSinceEpoch;

        while (idx < movements.length &&
            movements[idx].occurredAtMillis < cutoff) {
          final mv = movements[idx++];
          final convAbs = fxTable
              .convertMinor(
                amountMinor: mv.amountMinor.abs(),
                fromCurrency: mv.currency,
                toCurrency: normalizedBase,
              )
              .amountMinor;
          final signedConv = mv.amountMinor < 0 ? -convAbs : convAbs;
          cumulativeCash += signedConv;

          if (mv.occurredAtMillis >= windowStartMillis) {
            final cur = monthlyBars[m] ?? (inflow: 0, outflow: 0);
            final isDailyInflow =
                (mv.txType == 'deposit' && mv.entryRole == 'inflow') ||
                    (mv.txType == 'account_transfer' &&
                        mv.touchesOtherWorkspace &&
                        mv.entryRole == 'transfer_in');
            final isDailyOutflow =
                (mv.txType == 'withdrawal' && mv.entryRole == 'outflow') ||
                    (mv.txType == 'account_transfer' &&
                        mv.touchesOtherWorkspace &&
                        (mv.entryRole == 'transfer_out' ||
                            mv.entryRole == 'outflow'));

            if (isDailyInflow) {
              monthlyBars[m] = (
                inflow: cur.inflow + convAbs,
                outflow: cur.outflow,
              );
              windowInflow += convAbs;
            } else if (isDailyOutflow) {
              monthlyBars[m] = (
                inflow: cur.inflow,
                outflow: cur.outflow + convAbs,
              );
              windowOutflow += convAbs;
            }
          }
        }

        cashTrendSeries.add(
          LiquidCashPoint(monthStart: m, balanceMinor: cumulativeCash),
        );
      }

      final expenseRows = await _dao.fetchRootExpenseSpendInDaily(
        from: endMonth,
        to: nextMonth,
      );
      final expenseMap = <String, ({String name, int? cap, int spent})>{};
      var totalSpend = 0;
      for (final r in expenseRows) {
        final conv = r.spentMinor == 0
            ? 0
            : fxTable
                .convertMinor(
                  amountMinor: r.spentMinor,
                  fromCurrency: r.currency,
                  toCurrency: normalizedBase,
                )
                .amountMinor;
        int? convertedCap;
        if (r.budgetCap != null) {
          final capConv = fxTable.convertMinor(
            amountMinor: r.budgetCap!,
            fromCurrency: r.budgetCapCurrency,
            toCurrency: normalizedBase,
          );
          if (!capConv.missingRate) {
            convertedCap = capConv.amountMinor;
          }
        }
        final prev = expenseMap[r.rootId];
        expenseMap[r.rootId] = (
          name: r.rootName,
          cap: convertedCap,
          spent: (prev?.spent ?? 0) + conv,
        );
        totalSpend += conv;
      }

      final breakdown = expenseMap.entries
          .map(
            (e) => AllocationBreakdownItem(
              id: e.key,
              name: e.value.name,
              amountMinor: e.value.spent,
              sharePercent: DecimalMath.computeReturnPercent(
                profitLossMinor: e.value.spent,
                costBasisMinor: totalSpend,
              ),
              budgetCapMinor: e.value.cap,
            ),
          )
          .toList(growable: false)
        ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

      return DailyAnalyticsSummary(
        baseCurrency: normalizedBase,
        totalInflowMinor: windowInflow,
        totalOutflowMinor: windowOutflow,
        liquidDailyCashMinor: cumulativeCash,
        monthlySeries: months
            .map(
              (m) => MonthlyCashFlowBar(
                monthStart: m,
                inflowMinor: monthlyBars[m]?.inflow ?? 0,
                outflowMinor: monthlyBars[m]?.outflow ?? 0,
              ),
            )
            .toList(growable: false),
        expenseBreakdown: breakdown,
        cashTrendSeries: cashTrendSeries,
      );
    });
  }
}
