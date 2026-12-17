import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_shared_widgets.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/asset_pl_list_card.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/daily_insights_cards.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/investment_exposure_card.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/investment_health_card.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/investment_income_chart_card.dart';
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
        DailyCashflowSummaryCard(summary: summary),
        const SizedBox(height: AppSpacing.section),
        LedgerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Expense Breakdown vs. Caps',
                      style: AppTypography.titleMd(color: colors.onSurface),
                    ),
                  ),
                  Text(
                    'This month',
                    style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              AnalyticsSegmentedBar(
                items: summary.expenseBreakdown,
                palette: palette,
              ),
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
                      AnalyticsBreakdownTile(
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
        DailyPeriodSpendCard(summary: summary),
        const SizedBox(height: AppSpacing.section),
        DailyWeekdayRhythmCard(summary: summary),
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
        InvestmentHealthCard(summary: summary),
        const SizedBox(height: AppSpacing.section),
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
              const SizedBox(height: AppSpacing.sm),
              AnalyticsLegendRow(
                items: [
                  AnalyticsLegendItem(
                    label: 'Market Value',
                    color: colors.primary,
                  ),
                  AnalyticsLegendItem(
                    label: 'Net Funded',
                    color: colors.onSurfaceFaint,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              NetWorthLineChart(points: chartPoints),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        InvestmentExposureCard(summary: summary, palette: palette),
        const SizedBox(height: AppSpacing.section),
        InvestmentIncomeChartCard(summary: summary),
        const SizedBox(height: AppSpacing.section),
        AssetPlSection(summary: summary),
      ],
    );
  }
}
