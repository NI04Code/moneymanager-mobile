import 'dart:math' as math;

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
    int? daysBack,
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
      final nowLocal = DateTime.now();
      final endMonth = DateTime.utc(nowLocal.year, nowLocal.month, 1);

      final buckets = SegregatedAnalyticsDao.buildTimeBuckets(
        earliestOccurredAtMillis:
            movements.isEmpty ? null : movements.first.occurredAtMillis,
        monthsBack: monthsBack,
        daysBack: daysBack,
        nowLocal: nowLocal,
      );

      final windowStartMillis = buckets.first.windowStartMillis;
      final windowEndMillis = buckets.last.cutoffMillis;
      final monthlyBars = <DateTime, ({int inflow, int outflow})>{
        for (final b in buckets) b.labelDate: (inflow: 0, outflow: 0),
      };
      final weekdayTotals = <int, ({int amount, int count})>{
        for (var d = 1; d <= 7; d++) d: (amount: 0, count: 0),
      };
      final cashTrendSeries = <LiquidCashPoint>[];

      var idx = 0;
      var cumulativeCash = 0;
      var windowInflow = 0;
      var windowOutflow = 0;
      var totalWeekdaySpend = 0;
      var fundedToInv = 0;
      var returnedFromInv = 0;

      for (final b in buckets) {
        final m = b.labelDate;
        final cutoff = b.cutoffMillis;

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
            final isCrossTransfer =
                mv.txType == 'account_transfer' && mv.touchesOtherWorkspace;
            final isTransferIn =
                isCrossTransfer && mv.entryRole == 'transfer_in';
            final isTransferOut = isCrossTransfer &&
                (mv.entryRole == 'transfer_out' || mv.entryRole == 'outflow');
            final isDirectOutflow =
                mv.txType == 'withdrawal' && mv.entryRole == 'outflow';
            final isDailyInflow =
                (mv.txType == 'deposit' && mv.entryRole == 'inflow') ||
                    isTransferIn;
            final isDailyOutflow = isDirectOutflow || isTransferOut;

            if (isDailyInflow) {
              monthlyBars[m] = (
                inflow: cur.inflow + convAbs,
                outflow: cur.outflow,
              );
              windowInflow += convAbs;
              if (isTransferIn) returnedFromInv += convAbs;
            } else if (isDailyOutflow) {
              monthlyBars[m] = (
                inflow: cur.inflow,
                outflow: cur.outflow + convAbs,
              );
              windowOutflow += convAbs;
              if (isTransferOut) fundedToInv += convAbs;
              if (isDirectOutflow) {
                final wd = DateTime.fromMillisecondsSinceEpoch(
                  mv.occurredAtMillis,
                  isUtc: true,
                ).toLocal().weekday;
                final prev = weekdayTotals[wd]!;
                weekdayTotals[wd] = (
                  amount: prev.amount + convAbs,
                  count: prev.count + 1,
                );
                totalWeekdaySpend += convAbs;
              }
            }
          }
        }

        cashTrendSeries.add(
          LiquidCashPoint(monthStart: m, balanceMinor: cumulativeCash),
        );
      }

      final expenseRows = await _dao.fetchRootExpenseSpendInDaily(
        from: DateTime(endMonth.year, endMonth.month, 1).toUtc(),
        to: DateTime(endMonth.year, endMonth.month + 1, 1).toUtc(),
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

      final leafRows = await _dao.fetchDailyLeafSpend(
        from: DateTime.fromMillisecondsSinceEpoch(windowStartMillis, isUtc: true),
        to: DateTime.fromMillisecondsSinceEpoch(windowEndMillis, isUtc: true),
      );
      final leafMap = <String, ({String label, int spent})>{};
      var totalPeriodLeafSpend = 0;
      for (final r in leafRows) {
        final conv = fxTable
            .convertMinor(
              amountMinor: r.spentMinor,
              fromCurrency: r.currency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
        final prev = leafMap[r.categoryId];
        leafMap[r.categoryId] = (
          label: r.label,
          spent: (prev?.spent ?? 0) + conv,
        );
        totalPeriodLeafSpend += conv;
      }
      final periodTopCategories = (leafMap.entries
              .map(
                (e) => AllocationBreakdownItem(
                  id: e.key,
                  name: e.value.label,
                  amountMinor: e.value.spent,
                  sharePercent: DecimalMath.computeReturnPercent(
                    profitLossMinor: e.value.spent,
                    costBasisMinor: totalPeriodLeafSpend,
                  ),
                ),
              )
              .toList(growable: false)
            ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor)))
          .take(5)
          .toList(growable: false);

      final weekdayList = [
        for (var d = 1; d <= 7; d++)
          WeekdaySpendItem(
            weekday: d,
            amountMinor: weekdayTotals[d]!.amount,
            sharePercent: DecimalMath.computeReturnPercent(
              profitLossMinor: weekdayTotals[d]!.amount,
              costBasisMinor: totalWeekdaySpend,
            ),
            txCount: weekdayTotals[d]!.count,
          ),
      ];

      final todayEndLocal =
          DateTime(nowLocal.year, nowLocal.month, nowLocal.day + 1);
      final winStartLocal = DateTime.fromMillisecondsSinceEpoch(
        windowStartMillis,
        isUtc: true,
      ).toLocal();
      final winStartDate = DateTime(
        winStartLocal.year,
        winStartLocal.month,
        winStartLocal.day,
      );
      final windowDays =
          daysBack ?? math.max(1, todayEndLocal.difference(winStartDate).inDays);

      return DailyAnalyticsSummary(
        baseCurrency: normalizedBase,
        totalInflowMinor: windowInflow,
        totalOutflowMinor: windowOutflow,
        liquidDailyCashMinor: cumulativeCash,
        monthlySeries: buckets
            .map(
              (b) => MonthlyCashFlowBar(
                monthStart: b.labelDate,
                inflowMinor: monthlyBars[b.labelDate]?.inflow ?? 0,
                outflowMinor: monthlyBars[b.labelDate]?.outflow ?? 0,
              ),
            )
            .toList(growable: false),
        expenseBreakdown: breakdown,
        cashTrendSeries: cashTrendSeries,
        windowDays: windowDays,
        periodTopCategories: periodTopCategories,
        weekdaySpend: weekdayList,
        fundedToInvestmentMinor: fundedToInv,
        returnedFromInvestmentMinor: returnedFromInv,
      );
    });
  }
}
