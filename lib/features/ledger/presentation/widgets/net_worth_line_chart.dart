import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';

/// Clean Swiss dual-line chart comparing Net Worth (solid primary) against
/// Deposited Capital (dashed muted) over horizontal hairline gridlines.
class NetWorthLineChart extends StatelessWidget {
  const NetWorthLineChart({
    super.key,
    required this.points,
  });

  final List<NetWorthSeriesPoint> points;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (points.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(
            'No history data yet',
            style: AppTypography.bodySm(color: colors.onSurfaceMuted),
          ),
        ),
      );
    }

    final labels = _pickAxisLabels(points);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 120,
          child: CustomPaint(
            painter: _DualLinePainter(
              points: points,
              netWorthColor: colors.primary,
              depositedColor: colors.onSurfaceFaint,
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

  List<String> _pickAxisLabels(List<NetWorthSeriesPoint> pts) {
    final spanDays =
        pts.last.monthStart.difference(pts.first.monthStart).inDays.abs();
    final fmt = spanDays <= 45
        ? DateFormat('d MMM')
        : spanDays > 400
            ? DateFormat('MMM yy')
            : DateFormat('MMM');
    if (pts.length <= 6) {
      return pts.map((p) => fmt.format(p.monthStart)).toList(growable: false);
    }
    const targetCount = 6;
    return List.generate(
      targetCount,
      (i) {
        final idx = ((i * (pts.length - 1)) / (targetCount - 1)).round();
        return fmt.format(pts[idx].monthStart);
      },
      growable: false,
    );
  }
}

class _DualLinePainter extends CustomPainter {
  _DualLinePainter({
    required this.points,
    required this.netWorthColor,
    required this.depositedColor,
    required this.gridColor,
  });

  final List<NetWorthSeriesPoint> points;
  final Color netWorthColor;
  final Color depositedColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final factor in [0.16, 0.5, 0.84]) {
      final y = size.height * factor;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (points.isEmpty) return;

    var minVal = points.first.netWorthMinor;
    var maxVal = points.first.netWorthMinor;
    for (final p in points) {
      minVal = math.min(minVal, math.min(p.netWorthMinor, p.depositedMinor));
      maxVal = math.max(maxVal, math.max(p.netWorthMinor, p.depositedMinor));
    }
    if (minVal == maxVal) {
      minVal -= 100;
      maxVal += 100;
    }

    final span = (maxVal - minVal).toDouble();
    final topPad = size.height * 0.12;
    final usableHeight = size.height * 0.76;

    Offset pointFor(int index, int minorVal) {
      final x = points.length == 1
          ? size.width
          : (index / (points.length - 1)) * size.width;
      final normalized = (minorVal - minVal) / span;
      final y = topPad + (1 - normalized) * usableHeight;
      return Offset(x, y);
    }

    final depPoints = [
      for (var i = 0; i < points.length; i++)
        pointFor(i, points[i].depositedMinor),
    ];
    final nwPoints = [
      for (var i = 0; i < points.length; i++)
        pointFor(i, points[i].netWorthMinor),
    ];

    // Deposited Capital dashed line
    final depPaint = Paint()
      ..color = depositedColor
      ..strokeWidth = 1.75
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (depPoints.length == 1) {
      canvas.drawLine(
        Offset(0, depPoints.first.dy),
        depPoints.first,
        depPaint,
      );
    } else {
      for (var i = 0; i < depPoints.length - 1; i++) {
        _drawDashedSegment(canvas, depPoints[i], depPoints[i + 1], depPaint);
      }
    }

    // Net Worth solid line
    final nwPaint = Paint()
      ..color = netWorthColor
      ..strokeWidth = 2.25
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    if (nwPoints.length == 1) {
      path.moveTo(0, nwPoints.first.dy);
      path.lineTo(nwPoints.first.dx, nwPoints.first.dy);
    } else {
      path.moveTo(nwPoints.first.dx, nwPoints.first.dy);
      for (var i = 1; i < nwPoints.length; i++) {
        path.lineTo(nwPoints[i].dx, nwPoints[i].dy);
      }
    }
    canvas.drawPath(path, nwPaint);

    // Terminal dot
    final dotPaint = Paint()..color = netWorthColor;
    canvas.drawCircle(nwPoints.last, 3.5, dotPaint);
  }

  void _drawDashedSegment(Canvas canvas, Offset a, Offset b, Paint paint) {
    final totalLen = (b - a).distance;
    if (totalLen <= 0) return;
    const dashLen = 4.0;
    const gapLen = 3.0;
    final dir = (b - a) / totalLen;
    var dist = 0.0;
    while (dist < totalLen) {
      final end = math.min(dist + dashLen, totalLen);
      canvas.drawLine(a + dir * dist, a + dir * end, paint);
      dist += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant _DualLinePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.netWorthColor != netWorthColor ||
        oldDelegate.depositedColor != depositedColor ||
        oldDelegate.gridColor != gridColor;
  }
}
