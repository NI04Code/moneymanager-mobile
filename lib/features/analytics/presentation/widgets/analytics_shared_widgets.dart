import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';

/// Formats evenly spaced axis labels adapted to daily vs multi-year spans.
List<String> pickBucketAxisLabels(List<DateTime> dates) {
  if (dates.isEmpty) return const [];
  final spanDays = dates.last.difference(dates.first).inDays.abs();
  final fmt = spanDays <= 45
      ? DateFormat('d MMM')
      : spanDays > 400
          ? DateFormat('MMM yy')
          : DateFormat('MMM');
  if (dates.length <= 6) {
    return dates.map(fmt.format).toList(growable: false);
  }
  const targetCount = 6;
  return List.generate(
    targetCount,
    (i) {
      final idx = ((i * (dates.length - 1)) / (targetCount - 1)).round();
      return fmt.format(dates[idx]);
    },
    growable: false,
  );
}

class AnalyticsLegendItem {
  const AnalyticsLegendItem({required this.label, required this.color});

  final String label;
  final Color color;
}

class AnalyticsLegendRow extends StatelessWidget {
  const AnalyticsLegendRow({super.key, required this.items});

  final List<AnalyticsLegendItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: items
          .map(
            (item) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: item.color,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  item.label,
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
              ],
            ),
          )
          .toList(growable: false),
    );
  }
}

class AnalyticsTripletStrip extends StatelessWidget {
  const AnalyticsTripletStrip({
    super.key,
    required this.baseCurrency,
    required this.firstLabel,
    required this.firstMinor,
    required this.firstColor,
    this.firstShowPlus = true,
    required this.secondLabel,
    required this.secondMinor,
    required this.secondColor,
    required this.thirdLabel,
    required this.thirdMinor,
    required this.thirdColor,
    this.thirdShowPlus = false,
  });

  final String baseCurrency;
  final String firstLabel;
  final int firstMinor;
  final Color firstColor;
  final bool firstShowPlus;
  final String secondLabel;
  final int secondMinor;
  final Color secondColor;
  final String thirdLabel;
  final int thirdMinor;
  final Color thirdColor;
  final bool thirdShowPlus;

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
                  showPlusSign: firstShowPlus,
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
                    showPlusSign: thirdShowPlus,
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
        Text(
          label,
          style: AppTypography.labelSm(color: colors.onSurfaceMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        MoneyText(
          value,
          style: AppTypography.bodySm(color: color, tabular: true),
        ),
      ],
    );
  }
}

class AnalyticsSegmentedBar extends StatelessWidget {
  const AnalyticsSegmentedBar({
    super.key,
    required this.items,
    required this.palette,
  });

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

class AnalyticsBreakdownTile extends StatelessWidget {
  const AnalyticsBreakdownTile({
    super.key,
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
