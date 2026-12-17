import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_shared_widgets.dart';

class InvestmentIncomeChartCard extends StatelessWidget {
  const InvestmentIncomeChartCard({super.key, required this.summary});

  final InvestmentAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final periodNet =
        summary.windowDividendsMinor + summary.windowRealizedPlMinor;
    final hasData = summary.incomeSeries.any(
      (b) => b.dividendsMinor != 0 || b.realizedPlMinor != 0,
    );
    final yieldPct = summary.trailingDividendYieldPercent;
    final labels = pickBucketAxisLabels(
      summary.incomeSeries.map((b) => b.monthStart).toList(growable: false),
    );

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Dividends & Realized P/L',
                  style: AppTypography.titleMd(color: colors.onSurface),
                ),
              ),
              LedgerBadge(
                label: MoneyFormatter.formatCompactMinorUnits(
                  periodNet,
                  summary.baseCurrency,
                  showPlusSign: true,
                ),
                variant:
                    periodNet >= 0 ? LedgerBadgeVariant.gain : LedgerBadgeVariant.loss,
                tabular: true,
              ),
            ],
          ),
          if (yieldPct > Decimal.zero || summary.windowFeesPaidMinor > 0) ...[
            const SizedBox(height: 2),
            Text(
              [
                if (yieldPct > Decimal.zero)
                  'Yield on Cost ${MoneyFormatter.formatDecimal(yieldPct, maxFractionDigits: 2)}%',
                if (summary.windowFeesPaidMinor > 0)
                  'Period Fees ${MoneyFormatter.formatCompactMinorUnits(summary.windowFeesPaidMinor, summary.baseCurrency)}',
              ].join('  ·  '),
              style: AppTypography.labelSm(
                color: colors.onSurfaceMuted,
                tabular: true,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (!hasData)
            Text(
              'No dividends or realized sell P/L recorded in this window.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            )
          else ...[
            AnalyticsLegendRow(
              items: [
                AnalyticsLegendItem(label: 'Dividends', color: colors.gain),
                AnalyticsLegendItem(
                  label: 'Realized P/L',
                  color: colors.primary,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 108,
              child: CustomPaint(
                painter: _IncomeBarsPainter(
                  series: summary.incomeSeries,
                  dividendColor: colors.gain,
                  realizedGainColor: colors.primary,
                  realizedLossColor: colors.loss,
                  gridColor: colors.outline,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: labels
                  .map(
                    (label) => Text(
                      label,
                      style: AppTypography.labelSm(
                        color: colors.onSurfaceMuted,
                        tabular: true,
                      ),
                    ),
                  )
                  .toList(growable: false),
            ),
          ],
        ],
      ),
    );
  }
}

class _IncomeBarsPainter extends CustomPainter {
  _IncomeBarsPainter({
    required this.series,
    required this.dividendColor,
    required this.realizedGainColor,
    required this.realizedLossColor,
    required this.gridColor,
  });

  final List<InvestmentIncomeBar> series;
  final Color dividendColor;
  final Color realizedGainColor;
  final Color realizedLossColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    var maxPos = 0;
    var maxNeg = 0;
    for (final b in series) {
      maxPos = math.max(maxPos, b.dividendsMinor);
      if (b.realizedPlMinor >= 0) {
        maxPos = math.max(maxPos, b.realizedPlMinor);
      } else {
        maxNeg = math.max(maxNeg, -b.realizedPlMinor);
      }
    }
    if (maxPos == 0 && maxNeg == 0) return;

    final hasNeg = maxNeg > 0;
    final topPad = size.height * 0.10;
    final bottomPad = size.height * 0.08;
    final usable = size.height - topPad - bottomPad;
    final totalSpan = math.max(1, maxPos + maxNeg);
    final zeroY = hasNeg
        ? topPad + (maxPos / totalSpan) * usable
        : topPad + usable;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, zeroY), Offset(size.width, zeroY), gridPaint);
    canvas.drawLine(Offset(0, topPad), Offset(size.width, topPad), gridPaint);

    final slotWidth = size.width / series.length;
    final pairWidth = math.min(slotWidth * 0.68, 22.0);
    final gap = pairWidth > 10 ? 2.0 : 1.0;
    final barWidth = math.max(2.0, (pairWidth - gap) / 2);

    final divPaint = Paint()..color = dividendColor;
    final gainPaint = Paint()..color = realizedGainColor;
    final lossPaint = Paint()..color = realizedLossColor;

    for (var i = 0; i < series.length; i++) {
      final b = series[i];
      final centerX = (i + 0.5) * slotWidth;
      final leftX = centerX - (barWidth * 2 + gap) / 2;

      if (b.dividendsMinor > 0) {
        final h = math.max(2.0, (b.dividendsMinor / totalSpan) * usable);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(leftX, zeroY - h, barWidth, h),
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          divPaint,
        );
      }

      if (b.realizedPlMinor != 0) {
        final mag = b.realizedPlMinor.abs();
        final h = math.max(2.0, (mag / totalSpan) * usable);
        final rect = b.realizedPlMinor > 0
            ? Rect.fromLTWH(leftX + barWidth + gap, zeroY - h, barWidth, h)
            : Rect.fromLTWH(leftX + barWidth + gap, zeroY, barWidth, h);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          b.realizedPlMinor > 0 ? gainPaint : lossPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _IncomeBarsPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.dividendColor != dividendColor ||
        oldDelegate.realizedGainColor != realizedGainColor ||
        oldDelegate.realizedLossColor != realizedLossColor ||
        oldDelegate.gridColor != gridColor;
  }
}
