import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/analytics/data/datasources/segregated_analytics_dao.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/investment_analytics_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';

class InvestmentAnalyticsRepositoryImpl
    implements InvestmentAnalyticsRepository {
  InvestmentAnalyticsRepositoryImpl(this._dao);

  final SegregatedAnalyticsDao _dao;

  @override
  Stream<InvestmentAnalyticsSummary> watchInvestmentAnalytics({
    int? monthsBack = 6,
    required String baseCurrency,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    return _dao.watchInvestmentChanges().asyncMap((_) async {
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

      final posRows = await _dao.fetchInvestmentPositionsForAnalytics();
      final bucketMarket = <String, ({String name, int value})>{};
      final assetAgg = <String, _MutableAssetAgg>{};
      var totalMarketValue = 0;
      var totalCostBasis = 0;
      var totalRealized = 0;
      var totalDividends = 0;

      for (final p in posRows) {
        final costBase = fxTable
            .convertMinor(
              amountMinor: p.costBasisMinor,
              fromCurrency: p.positionCurrency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
        final realizedBase = fxTable
            .convertMinor(
              amountMinor: p.realizedPlMinor,
              fromCurrency: p.positionCurrency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
        final divBase = fxTable
            .convertMinor(
              amountMinor: p.dividendsMinor,
              fromCurrency: p.positionCurrency,
              toCurrency: normalizedBase,
            )
            .amountMinor;

        var marketBase = 0;
        if (p.unitsHeld > Decimal.zero && p.lastPrice > Decimal.zero) {
          final rate = fxTable.resolveRate(
            fromCurrency: p.assetCurrency,
            toCurrency: normalizedBase,
          );
          if (rate != null) {
            marketBase = DecimalMath.decimalToMinorUnits(
              (p.unitsHeld * p.lastPrice) * rate,
              normalizedBase,
            );
          }
        }

        totalMarketValue += marketBase;
        totalCostBasis += costBase;
        totalRealized += realizedBase;
        totalDividends += divBase;

        final prevBucket = bucketMarket[p.rootId];
        bucketMarket[p.rootId] = (
          name: p.rootName,
          value: (prevBucket?.value ?? 0) + marketBase,
        );

        final agg = assetAgg.putIfAbsent(
          p.assetId,
          () => _MutableAssetAgg(
            ticker: p.ticker,
            name: p.assetName,
            currency: normalizedBase,
          ),
        );
        agg.marketValueMinor += marketBase;
        agg.costBasisMinor += costBase;
        agg.realizedPlMinor += realizedBase;
        agg.dividendsMinor += divBase;
      }

      final unrealizedPl = totalMarketValue - totalCostBasis;
      final movements = await _dao.fetchEntriesByAccountType('investment');
      final nowUtc = DateTime.now().toUtc();
      final endMonth = DateTime.utc(nowUtc.year, nowUtc.month, 1);
      final months = SegregatedAnalyticsDao.buildMonthWindow(
        earliestOccurredAtMillis:
            movements.isEmpty ? null : movements.first.occurredAtMillis,
        monthsBack: monthsBack,
        endMonth: endMonth,
      );

      var idx = 0;
      var cumulativeBuyingPower = 0;
      var cumulativeFunded = 0;
      var cumulativeCost = 0;
      final series = <PortfolioSeriesPoint>[];

      for (var i = 0; i < months.length; i++) {
        final m = months[i];
        final nextMonth = m.month == 12
            ? DateTime.utc(m.year + 1, 1, 1)
            : DateTime.utc(m.year, m.month + 1, 1);
        final cutoff = nextMonth.millisecondsSinceEpoch;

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
          cumulativeBuyingPower += signedConv;

          if (mv.txType == 'deposit' ||
              mv.txType == 'account_transfer' ||
              mv.txType == 'balance_adjustment') {
            cumulativeFunded += signedConv;
          } else if (mv.entryRole == 'asset_buy_cash' ||
              mv.entryRole == 'asset_buy_fee') {
            cumulativeCost += convAbs;
          } else if (mv.entryRole == 'asset_sell_proceeds') {
            cumulativeCost -= convAbs;
          }
        }

        final isLast = i == months.length - 1;
        final monthMarket = isLast
            ? totalMarketValue + cumulativeBuyingPower
            : cumulativeCost + cumulativeBuyingPower;
        series.add(
          PortfolioSeriesPoint(
            monthStart: m,
            marketValueMinor: monthMarket,
            netFundedMinor: cumulativeFunded,
          ),
        );
      }

      final allocation = bucketMarket.entries
          .map(
            (e) => AllocationBreakdownItem(
              id: e.key,
              name: e.value.name,
              amountMinor: e.value.value,
              sharePercent: DecimalMath.computeReturnPercent(
                profitLossMinor: e.value.value,
                costBasisMinor: totalMarketValue,
              ),
            ),
          )
          .toList(growable: false)
        ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

      final assetItems = assetAgg.entries
          .map((e) {
            final a = e.value;
            final unrealized = a.marketValueMinor - a.costBasisMinor;
            return AssetPlItem(
              assetId: e.key,
              ticker: a.ticker,
              name: a.name,
              currency: a.currency,
              marketValueMinor: a.marketValueMinor,
              costBasisMinor: a.costBasisMinor,
              unrealizedPlMinor: unrealized,
              realizedPlMinor: a.realizedPlMinor,
              dividendsMinor: a.dividendsMinor,
              returnPercent: DecimalMath.computeReturnPercent(
                profitLossMinor: unrealized + a.realizedPlMinor + a.dividendsMinor,
                costBasisMinor: a.costBasisMinor,
              ),
            );
          })
          .toList(growable: false)
        ..sort((a, b) => b.marketValueMinor.compareTo(a.marketValueMinor));

      return InvestmentAnalyticsSummary(
        baseCurrency: normalizedBase,
        totalMarketValueMinor: totalMarketValue + cumulativeBuyingPower,
        totalNetFundedMinor: cumulativeFunded,
        totalBuyingPowerMinor: cumulativeBuyingPower,
        totalCostBasisMinor: totalCostBasis,
        unrealizedPlMinor: unrealizedPl,
        realizedPlMinor: totalRealized,
        totalDividendsMinor: totalDividends,
        performanceSeries: series,
        portfolioAllocation: allocation,
        assetPlItems: assetItems,
      );
    });
  }
}

class _MutableAssetAgg {
  _MutableAssetAgg({
    required this.ticker,
    required this.name,
    required this.currency,
  });

  final String ticker;
  final String name;
  final String currency;
  int marketValueMinor = 0;
  int costBasisMinor = 0;
  int realizedPlMinor = 0;
  int dividendsMinor = 0;
}
