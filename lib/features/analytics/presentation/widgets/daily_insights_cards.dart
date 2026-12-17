import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_shared_widgets.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/inflow_outflow_bar_chart.dart';

class DailyCashflowSummaryCard extends StatelessWidget {
  const DailyCashflowSummaryCard({super.key, required this.summary});

  final DailyAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final savingsPct = summary.savingsRatePercent;
    final hasInflow = summary.totalInflowMinor > 0;
    final savingsLabel = hasInflow
        ? '${MoneyFormatter.formatDecimal(savingsPct, maxFractionDigits: 1)}%'
        : '—';
    final savingsColor = !hasInflow
        ? colors.onSurfaceMuted
        : savingsPct >= Decimal.zero
            ? colors.gain
            : colors.loss;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Cashflow & Burn Rate',
                  style: AppTypography.titleMd(color: colors.onSurface),
                ),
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
          AnalyticsTripletStrip(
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
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MetricPill(
                  label: 'Savings Rate',
                  value: savingsLabel,
                  valueColor: savingsColor,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MetricPill(
                  label: 'Daily Burn',
                  value:
                      '${MoneyFormatter.formatCompactMinorUnits(summary.avgDailyBurnMinor, summary.baseCurrency)} / d',
                  valueColor: colors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          InflowOutflowBarChart(series: summary.monthlySeries),
        ],
      ),
    );
  }
}

class DailyPeriodSpendCard extends StatelessWidget {
  const DailyPeriodSpendCard({super.key, required this.summary});

  final DailyAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final items = summary.periodTopCategories;
    final maxMinor = items.isEmpty
        ? 0
        : items.map((e) => e.amountMinor).reduce(math.max);

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Top Spending Categories',
                  style: AppTypography.titleMd(color: colors.onSurface),
                ),
              ),
              Text(
                'Selected period',
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            Text(
              'No expense withdrawals recorded in this window.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            )
          else
            Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  _PeriodCategoryRow(
                    rank: i + 1,
                    name: items[i].name,
                    sharePercent: items[i].sharePercent,
                    amountMinor: items[i].amountMinor,
                    maxMinor: maxMinor,
                    baseCurrency: summary.baseCurrency,
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _PeriodCategoryRow extends StatelessWidget {
  const _PeriodCategoryRow({
    required this.rank,
    required this.name,
    required this.sharePercent,
    required this.amountMinor,
    required this.maxMinor,
    required this.baseCurrency,
  });

  final int rank;
  final String name;
  final Decimal sharePercent;
  final int amountMinor;
  final int maxMinor;
  final String baseCurrency;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final barFlex = maxMinor > 0 ? ((amountMinor * 1000) ~/ maxMinor).clamp(1, 1000) : 0;
    final pctText =
        '${MoneyFormatter.formatDecimal(sharePercent, maxFractionDigits: 1)}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              '$rank.',
              style: AppTypography.labelSm(
                color: colors.onSurfaceMuted,
                tabular: true,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                name,
                style: AppTypography.bodySm(color: colors.onSurface),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            MoneyText(
              '$pctText · ${MoneyFormatter.formatCompactMinorUnits(amountMinor, baseCurrency)}',
              style: AppTypography.bodySm(
                color: colors.onSurface,
                fontWeight: FontWeight.w500,
                tabular: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xs),
          child: SizedBox(
            height: 6,
            child: Row(
              children: [
                if (barFlex > 0)
                  Expanded(
                    flex: barFlex,
                    child: Container(color: colors.primary),
                  ),
                if (1000 - barFlex > 0)
                  Expanded(
                    flex: 1000 - barFlex,
                    child: Container(color: colors.surfaceSunken),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class DailyWeekdayRhythmCard extends StatelessWidget {
  const DailyWeekdayRhythmCard({super.key, required this.summary});

  final DailyAnalyticsSummary summary;

  static const _labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final items = summary.weekdaySpend;
    final maxMinor = items.isEmpty
        ? 0
        : items.map((e) => e.amountMinor).reduce(math.max);
    final peakItem = maxMinor <= 0 || items.isEmpty
        ? null
        : items.reduce((a, b) => b.amountMinor > a.amountMinor ? b : a);
    final hasInvTransfer = summary.fundedToInvestmentMinor > 0 ||
        summary.returnedFromInvestmentMinor > 0;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Spending Rhythm (Mon–Sun)',
                  style: AppTypography.titleMd(color: colors.onSurface),
                ),
              ),
              if (peakItem != null)
                LedgerBadge(
                  label: 'Peak: ${_labels[peakItem.weekday - 1]}',
                  variant: LedgerBadgeVariant.neutral,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (maxMinor <= 0)
            Text(
              'No expense withdrawals yet to show weekday habits.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            )
          else
            SizedBox(
              height: 92,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                        ),
                        child: _WeekdayBarColumn(
                          label: _labels[items[i].weekday - 1],
                          amountMinor: items[i].amountMinor,
                          maxMinor: maxMinor,
                          isPeak: peakItem?.weekday == items[i].weekday,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          if (hasInvTransfer) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colors.outline, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _MetricPill(
                      label: 'Funded to Investments',
                      value: MoneyFormatter.formatCompactMinorUnits(
                        summary.fundedToInvestmentMinor,
                        summary.baseCurrency,
                      ),
                      valueColor: colors.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MetricPill(
                      label: 'Returned from Inv.',
                      value: MoneyFormatter.formatCompactMinorUnits(
                        summary.returnedFromInvestmentMinor,
                        summary.baseCurrency,
                      ),
                      valueColor: colors.gain,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeekdayBarColumn extends StatelessWidget {
  const _WeekdayBarColumn({
    required this.label,
    required this.amountMinor,
    required this.maxMinor,
    required this.isPeak,
  });

  final String label;
  final int amountMinor;
  final int maxMinor;
  final bool isPeak;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final ratio = maxMinor > 0 ? (amountMinor / maxMinor).clamp(0.0, 1.0) : 0.0;
    final barHeight = amountMinor <= 0 ? 4.0 : math.max(6.0, 56.0 * ratio);
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          height: barHeight,
          decoration: BoxDecoration(
            color: amountMinor <= 0
                ? colors.surfaceSunken
                : (isPeak ? colors.warning : colors.primary),
            borderRadius: BorderRadius.circular(AppRadius.xs),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: AppTypography.labelSm(
            color: isPeak ? colors.onSurface : colors.onSurfaceMuted,
          ).copyWith(
            fontWeight: isPeak ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _MetricPill extends StatelessWidget {
  const _MetricPill({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.regular),
        border: Border.all(color: colors.outline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSm(color: colors.onSurfaceMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          MoneyText(
            value,
            style: AppTypography.bodySm(
              color: valueColor,
              fontWeight: FontWeight.w600,
              tabular: true,
            ),
          ),
        ],
      ),
    );
  }
}
