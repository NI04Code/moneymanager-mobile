import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/net_worth_line_chart.dart';

class DailyAnalyticsPanel extends StatelessWidget {
  const DailyAnalyticsPanel({super.key, required this.summary});

  final DailyAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final palette = [
      colors.primary,
      colors.gain,
      colors.warning,
      colors.onSurfaceMuted,
    ];

    final trendPoints = summary.cashTrendSeries
        .map(
          (p) => NetWorthSeriesPoint(
            monthStart: p.monthStart,
            netWorthMinor: p.balanceMinor,
            depositedMinor: p.balanceMinor,
          ),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Monthly Inflow vs. Outflow',
                    style: AppTypography.titleMd(color: colors.onSurface),
                  ),
                  LedgerBadge(
                    label: MoneyFormatter.formatCompactMinorUnits(
                      summary.netCashFlowMinor,
                      summary.baseCurrency,
                      showPlusSign: true,
                    ),
                    variant: summary.netCashFlowMinor >= 0
                        ? LedgerBadgeVariant.gain
                        : LedgerBadgeVariant.loss,
                    tabular: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _TripletStrip(
                baseCurrency: summary.baseCurrency,
                firstLabel: 'Inflow',
                firstMinor: summary.totalInflowMinor,
                firstColor: colors.gain,
                secondLabel: 'Outflow',
                secondMinor: -summary.totalOutflowMinor,
                secondColor: colors.loss,
                thirdLabel: 'Liquid Cash',
                thirdMinor: summary.liquidDailyCashMinor,
                thirdColor: colors.onSurface,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        LedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Expense Breakdown vs. Caps',
                style: AppTypography.titleMd(color: colors.onSurface),
              ),
              const SizedBox(height: AppSpacing.md),
              _SegmentedBar(items: summary.expenseBreakdown, palette: palette),
              const SizedBox(height: AppSpacing.md),
              if (summary.expenseBreakdown.isEmpty)
                Text(
                  'No daily expense categories recorded in this window.',
                  style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                )
              else
                Column(
                  children: [
                    for (var i = 0;
                        i < summary.expenseBreakdown.length;
                        i++) ...[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: colors.outline),
                      _BreakdownTile(
                        item: summary.expenseBreakdown[i],
                        dotColor: palette[i % palette.length],
                        baseCurrency: summary.baseCurrency,
                        showCapRatio: true,
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        LedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Liquid Daily Cash Trend',
                    style: AppTypography.titleMd(color: colors.onSurface),
                  ),
                  MoneyText(
                    MoneyFormatter.formatCompactMinorUnits(
                      summary.liquidDailyCashMinor,
                      summary.baseCurrency,
                    ),
                    style: AppTypography.bodySm(
                      color: colors.onSurfaceMuted,
                      tabular: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              NetWorthLineChart(points: trendPoints),
            ],
          ),
        ),
      ],
    );
  }
}

class InvestmentAnalyticsPanel extends StatelessWidget {
  const InvestmentAnalyticsPanel({super.key, required this.summary});

  final InvestmentAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final palette = [
      colors.primary,
      colors.gain,
      colors.warning,
      colors.onSurfaceMuted,
    ];
    final gainColor =
        summary.organicGainMinor >= 0 ? colors.gain : colors.loss;
    final chartPoints = summary.performanceSeries
        .map(
          (p) => NetWorthSeriesPoint(
            monthStart: p.monthStart,
            netWorthMinor: p.marketValueMinor,
            depositedMinor: p.netFundedMinor,
          ),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Market Value vs. Net Funded',
                style: AppTypography.titleMd(color: colors.onSurface),
              ),
              const SizedBox(height: 2),
              MoneyText(
                'Organic Gain: ${MoneyFormatter.formatMinorUnits(summary.organicGainMinor, summary.baseCurrency, showPlusSign: true)}',
                style: AppTypography.bodySm(color: gainColor, tabular: true),
              ),
              const SizedBox(height: AppSpacing.md),
              NetWorthLineChart(points: chartPoints),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        LedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Portfolio Allocation',
                    style: AppTypography.titleMd(color: colors.onSurface),
                  ),
                  Text(
                    '100.0%',
                    style: AppTypography.labelSm(
                      color: colors.onSurfaceMuted,
                      tabular: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _SegmentedBar(
                items: summary.portfolioAllocation,
                palette: palette,
              ),
              const SizedBox(height: AppSpacing.md),
              if (summary.portfolioAllocation.isEmpty)
                Text(
                  'No open investment holdings yet.',
                  style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                )
              else
                Column(
                  children: [
                    for (var i = 0;
                        i < summary.portfolioAllocation.length;
                        i++) ...[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: colors.outline),
                      _BreakdownTile(
                        item: summary.portfolioAllocation[i],
                        dotColor: palette[i % palette.length],
                        baseCurrency: summary.baseCurrency,
                        showCapRatio: false,
                      ),
                    ],
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        Text(
          'P&L by Asset',
          style: AppTypography.labelLg(color: colors.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (summary.assetPlItems.isEmpty)
          LedgerCard(
            child: Text(
              'No asset P&L data yet.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          )
        else
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < summary.assetPlItems.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.outline),
                  _AssetPlTile(item: summary.assetPlItems[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _TripletStrip extends StatelessWidget {
  const _TripletStrip({
    required this.baseCurrency,
    required this.firstLabel,
    required this.firstMinor,
    required this.firstColor,
    required this.secondLabel,
    required this.secondMinor,
    required this.secondColor,
    required this.thirdLabel,
    required this.thirdMinor,
    required this.thirdColor,
  });

  final String baseCurrency;
  final String firstLabel;
  final int firstMinor;
  final Color firstColor;
  final String secondLabel;
  final int secondMinor;
  final Color secondColor;
  final String thirdLabel;
  final int thirdMinor;
  final Color thirdColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outline, width: 1)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _StripStat(
                label: firstLabel,
                value: MoneyFormatter.formatMinorUnits(
                  firstMinor,
                  baseCurrency,
                  showSymbol: false,
                  showPlusSign: true,
                ),
                color: firstColor,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: colors.outline),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: _StripStat(
                  label: secondLabel,
                  value: MoneyFormatter.formatMinorUnits(
                    secondMinor,
                    baseCurrency,
                    showSymbol: false,
                  ),
                  color: secondColor,
                ),
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: colors.outline),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.sm),
                child: _StripStat(
                  label: thirdLabel,
                  value: MoneyFormatter.formatMinorUnits(
                    thirdMinor,
                    baseCurrency,
                    showSymbol: false,
                  ),
                  color: thirdColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StripStat extends StatelessWidget {
  const _StripStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSm(color: colors.onSurfaceMuted)),
        const SizedBox(height: 2),
        MoneyText(
          value,
          style: AppTypography.bodySm(color: color, tabular: true),
        ),
      ],
    );
  }
}

class _SegmentedBar extends StatelessWidget {
  const _SegmentedBar({required this.items, required this.palette});

  final List<AllocationBreakdownItem> items;
  final List<Color> palette;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final total = items.fold<int>(0, (acc, i) => acc + i.amountMinor.abs());
    if (items.isEmpty || total == 0) {
      return Container(
        height: 12,
        decoration: BoxDecoration(
          color: colors.surfaceSunken,
          borderRadius: BorderRadius.circular(AppRadius.xs),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xs),
      child: SizedBox(
        height: 12,
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              if (items[i].amountMinor > 0)
                Expanded(
                  flex: items[i].amountMinor.clamp(1, 1 << 30),
                  child: Container(
                    margin: EdgeInsets.only(right: i == items.length - 1 ? 0 : 2),
                    color: palette[i % palette.length],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownTile extends StatelessWidget {
  const _BreakdownTile({
    required this.item,
    required this.dotColor,
    required this.baseCurrency,
    required this.showCapRatio,
  });

  final AllocationBreakdownItem item;
  final Color dotColor;
  final String baseCurrency;
  final bool showCapRatio;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final cap = item.budgetCapMinor;
    final overCap = showCapRatio && cap != null && item.amountMinor > cap;
    final shareText =
        '${MoneyFormatter.formatDecimal(item.sharePercent, maxFractionDigits: 1)}%';
    final amountText = MoneyFormatter.formatCompactMinorUnits(
      item.amountMinor,
      baseCurrency,
    );
    final trailingText = showCapRatio
        ? (cap != null
            ? '$amountText / ${MoneyFormatter.formatCompactMinorUnits(cap, baseCurrency)}'
            : amountText)
        : '$shareText · $amountText';

    String? capPercentText;
    if (showCapRatio && cap != null) {
      if (cap > 0) {
        final capPct = DecimalMath.computeReturnPercent(
          profitLossMinor: item.amountMinor,
          costBasisMinor: cap,
        );
        capPercentText =
            '${MoneyFormatter.formatDecimal(capPct, maxFractionDigits: 1)}% of cap';
      } else {
        capPercentText = overCap ? 'Over cap' : '0% of cap';
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: dotColor,
                        borderRadius: BorderRadius.circular(AppRadius.xs),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        item.name,
                        style: AppTypography.bodySm(color: colors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              MoneyText(
                trailingText,
                style: AppTypography.bodySm(
                  color: overCap ? colors.loss : colors.onSurface,
                  fontWeight: FontWeight.w500,
                  tabular: true,
                ),
              ),
            ],
          ),
          if (showCapRatio) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(left: 10 + AppSpacing.sm),
              child: Row(
                children: [
                  Text(
                    '$shareText of spend',
                    style: AppTypography.labelSm(
                      color: colors.onSurfaceMuted,
                      tabular: true,
                    ),
                  ),
                  if (capPercentText != null) ...[
                    Text(
                      '  ·  ',
                      style: AppTypography.labelSm(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                    Text(
                      capPercentText,
                      style: AppTypography.labelSm(
                        color: overCap ? colors.loss : colors.onSurfaceMuted,
                        tabular: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AssetPlTile extends StatelessWidget {
  const _AssetPlTile({required this.item});

  final AssetPlItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final totalGain =
        item.unrealizedPlMinor + item.realizedPlMinor + item.dividendsMinor;
    final isGain = totalGain >= 0;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.ticker,
                  style: AppTypography.bodyMd(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                MoneyText(
                  'Unrealized ${MoneyFormatter.formatCompactMinorUnits(item.unrealizedPlMinor, item.currency, showPlusSign: true)} · Realized ${MoneyFormatter.formatCompactMinorUnits(item.realizedPlMinor + item.dividendsMinor, item.currency, showPlusSign: true)}',
                  style: AppTypography.bodySm(
                    color: colors.onSurfaceMuted,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          LedgerBadge(
            label:
                '${MoneyFormatter.formatDecimal(item.returnPercent, maxFractionDigits: 1, showPlusSign: true)}%',
            variant: isGain ? LedgerBadgeVariant.gain : LedgerBadgeVariant.loss,
            tabular: true,
          ),
        ],
      ),
    );
  }
}
