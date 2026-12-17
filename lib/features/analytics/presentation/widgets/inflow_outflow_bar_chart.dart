import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_shared_widgets.dart';

/// Grouped bar chart comparing inflow (gain) and outflow (loss) per bucket.
class InflowOutflowBarChart extends StatelessWidget {
  const InflowOutflowBarChart({
    super.key,
    required this.series,
  });

  final List<MonthlyCashFlowBar> series;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasValues =
        series.any((b) => b.inflowMinor > 0 || b.outflowMinor > 0);
    if (series.isEmpty || !hasValues) {
      return SizedBox(
        height: 92,
        child: Center(
          child: Text(
            'No inflow/outflow activity in this window.',
            style: AppTypography.bodySm(color: colors.onSurfaceMuted),
          ),
        ),
      );
    }

    final labels = pickBucketAxisLabels(
      series.map((b) => b.monthStart).toList(growable: false),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnalyticsLegendRow(
          items: [
            AnalyticsLegendItem(label: 'Inflow', color: colors.gain),
            AnalyticsLegendItem(label: 'Outflow', color: colors.loss),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: 108,
          child: CustomPaint(
            painter: _InflowOutflowPainter(
              series: series,
              inflowColor: colors.gain,
              outflowColor: colors.loss,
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
    );
  }
}

class _InflowOutflowPainter extends CustomPainter {
  _InflowOutflowPainter({
    required this.series,
    required this.inflowColor,
    required this.outflowColor,
    required this.gridColor,
  });

  final List<MonthlyCashFlowBar> series;
  final Color inflowColor;
  final Color outflowColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final factor in [0.15, 0.55, 0.95]) {
      final y = size.height * factor;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    var maxVal = 0;
    for (final b in series) {
      maxVal = math.max(maxVal, math.max(b.inflowMinor, b.outflowMinor));
    }
    if (maxVal <= 0) return;

    final baselineY = size.height * 0.95;
    final usableHeight = size.height * 0.80;
    final slotWidth = size.width / series.length;
    final pairWidth = math.min(slotWidth * 0.68, 22.0);
    final barGap = pairWidth > 10 ? 2.0 : 1.0;
    final barWidth = math.max(2.0, (pairWidth - barGap) / 2);

    final inflowPaint = Paint()..color = inflowColor;
    final outflowPaint = Paint()..color = outflowColor;

    for (var i = 0; i < series.length; i++) {
      final b = series[i];
      final centerX = (i + 0.5) * slotWidth;
      final leftX = centerX - (barWidth * 2 + barGap) / 2;

      if (b.inflowMinor > 0) {
        final h = math.max(2.0, (b.inflowMinor / maxVal) * usableHeight);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(leftX, baselineY - h, barWidth, h),
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          inflowPaint,
        );
      }
      if (b.outflowMinor > 0) {
        final h = math.max(2.0, (b.outflowMinor / maxVal) * usableHeight);
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(
              leftX + barWidth + barGap,
              baselineY - h,
              barWidth,
              h,
            ),
            topLeft: const Radius.circular(2),
            topRight: const Radius.circular(2),
          ),
          outflowPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _InflowOutflowPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.inflowColor != inflowColor ||
        oldDelegate.outflowColor != outflowColor ||
        oldDelegate.gridColor != gridColor;
  }
}
