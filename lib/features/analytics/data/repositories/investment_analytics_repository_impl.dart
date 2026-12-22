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
    int? daysBack,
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
      final accountMarket = <String, ({String name, int value})>{};
      final currencyMarket = <String, ({String name, int value})>{};
      final assetClassMarket = <String, ({String name, int value})>{};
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
              amountMinor: p.realizedPlMinor.abs(),
              fromCurrency: p.positionCurrency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
        final signedRealizedBase =
            p.realizedPlMinor < 0 ? -realizedBase : realizedBase;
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
        totalRealized += signedRealizedBase;
        totalDividends += divBase;

        _accumulateBucket(bucketMarket, p.rootId, p.rootName, marketBase);
        _accumulateBucket(
          accountMarket,
          p.accountId,
          p.accountName,
          marketBase,
        );
        final assetCcy = p.assetCurrency.trim().toUpperCase();
        _accumulateBucket(currencyMarket, assetCcy, assetCcy, marketBase);
        _accumulateBucket(
          assetClassMarket,
          p.assetClass,
          _formatAssetClassLabel(p.assetClass),
          marketBase,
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
        agg.realizedPlMinor += signedRealizedBase;
        agg.dividendsMinor += divBase;
      }

      final unrealizedPl = totalMarketValue - totalCostBasis;
      final movements = await _dao.fetchEntriesByAccountType('investment');
      final buckets = SegregatedAnalyticsDao.buildTimeBuckets(
        earliestOccurredAtMillis:
            movements.isEmpty ? null : movements.first.occurredAtMillis,
        monthsBack: monthsBack,
        daysBack: daysBack,
        nowLocal: DateTime.now(),
      );

      var idx = 0;
      var cumulativeBuyingPower = 0;
      var cumulativeFunded = 0;
      var cumulativeCost = 0;
      final series = <PortfolioSeriesPoint>[];

      for (var i = 0; i < buckets.length; i++) {
        final b = buckets[i];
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

        final isLast = i == buckets.length - 1;
        final monthMarket = isLast
            ? totalMarketValue + cumulativeBuyingPower
            : cumulativeCost + cumulativeBuyingPower;
        series.add(
          PortfolioSeriesPoint(
            monthStart: b.labelDate,
            marketValueMinor: monthMarket,
            netFundedMinor: cumulativeFunded,
          ),
        );
      }

      final tradeRows = await _dao.fetchInvestmentTradeIncomeRows();
      final windowStartMillis = buckets.first.windowStartMillis;
      final windowEndMillis = buckets.last.cutoffMillis;
      final incomeBars = <DateTime, ({int div, int realized, int fees})>{
        for (final b in buckets) b.labelDate: (div: 0, realized: 0, fees: 0),
      };
      var totalFeesPaid = 0;
      var windowDividends = 0;
      var windowRealized = 0;
      var windowFeesPaid = 0;
      var tIdx = 0;

      for (final b in buckets) {
        while (tIdx < tradeRows.length &&
            tradeRows[tIdx].executedAtMillis < b.cutoffMillis) {
          final tr = tradeRows[tIdx++];
          final feeBase = tr.feeMinor == 0
              ? 0
              : fxTable
                  .convertMinor(
                    amountMinor: tr.feeMinor,
                    fromCurrency: tr.currency,
                    toCurrency: normalizedBase,
                  )
                  .amountMinor;
          totalFeesPaid += feeBase;

          final divBase = tr.tradeType == 'dividend' && tr.netCashImpactMinor > 0
              ? fxTable
                  .convertMinor(
                    amountMinor: tr.netCashImpactMinor,
                    fromCurrency: tr.currency,
                    toCurrency: normalizedBase,
                  )
                  .amountMinor
              : 0;

          final realizedAbs = tr.realizedPlMinor == 0
              ? 0
              : fxTable
                  .convertMinor(
                    amountMinor: tr.realizedPlMinor.abs(),
                    fromCurrency: tr.currency,
                    toCurrency: normalizedBase,
                  )
                  .amountMinor;
          final realizedBase =
              tr.realizedPlMinor < 0 ? -realizedAbs : realizedAbs;

          if (tr.executedAtMillis >= windowStartMillis &&
              tr.executedAtMillis < windowEndMillis) {
            final cur = incomeBars[b.labelDate]!;
            incomeBars[b.labelDate] = (
              div: cur.div + divBase,
              realized: cur.realized + realizedBase,
              fees: cur.fees + feeBase,
            );
            windowDividends += divBase;
            windowRealized += realizedBase;
            windowFeesPaid += feeBase;
          }
        }
      }
      while (tIdx < tradeRows.length) {
        final tr = tradeRows[tIdx++];
        if (tr.feeMinor > 0) {
          totalFeesPaid += fxTable
              .convertMinor(
                amountMinor: tr.feeMinor,
                fromCurrency: tr.currency,
                toCurrency: normalizedBase,
              )
              .amountMinor;
        }
      }

      final allocation = _buildAllocationList(bucketMarket, totalMarketValue);
      final accountAlloc = _buildAllocationList(accountMarket, totalMarketValue);
      final currencyAlloc =
          _buildAllocationList(currencyMarket, totalMarketValue);
      final assetClassAlloc =
          _buildAllocationList(assetClassMarket, totalMarketValue);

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
        totalFeesPaidMinor: totalFeesPaid,
        windowDividendsMinor: windowDividends,
        windowRealizedPlMinor: windowRealized,
        windowFeesPaidMinor: windowFeesPaid,
        accountAllocation: accountAlloc,
        currencyAllocation: currencyAlloc,
        assetClassAllocation: assetClassAlloc,
        incomeSeries: buckets
            .map(
              (b) => InvestmentIncomeBar(
                monthStart: b.labelDate,
                dividendsMinor: incomeBars[b.labelDate]?.div ?? 0,
                realizedPlMinor: incomeBars[b.labelDate]?.realized ?? 0,
                feesPaidMinor: incomeBars[b.labelDate]?.fees ?? 0,
              ),
            )
            .toList(growable: false),
      );
    });
  }

  static void _accumulateBucket(
    Map<String, ({String name, int value})> map,
    String key,
    String name,
    int delta,
  ) {
    if (delta <= 0) return;
    final prev = map[key];
    map[key] = (name: name, value: (prev?.value ?? 0) + delta);
  }

  static List<AllocationBreakdownItem> _buildAllocationList(
    Map<String, ({String name, int value})> map,
    int totalMarketValue,
  ) {
    return map.entries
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
  }

  static String _formatAssetClassLabel(String raw) => switch (raw) {
        'stock' => 'Stocks',
        'etf' => 'ETFs',
        'crypto' => 'Crypto',
        'mutual_fund' => 'Mutual Funds',
        'bond' => 'Bonds',
        'commodity' => 'Gold / Commodities',
        'deposito' => 'Deposito',
        _ => 'Other',
      };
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
