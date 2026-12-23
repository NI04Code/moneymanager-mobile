import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';

/// Displays a category icon wrapped in a circular budget-cap progress ring
/// when [capMinor] is positive.
///
/// The ring fills clockwise with [spentMinor] / [capMinor] and shifts color:
/// green (<50%) -> yellow (50–74%) -> orange (75–100%) -> red (>100%).
class CategoryCapIcon extends StatelessWidget {
  const CategoryCapIcon({
    super.key,
    required this.icon,
    this.capMinor,
    this.spentMinor = 0,
    this.size = 34,
    this.iconSize = 18,
    this.strokeWidth = 2.75,
    this.defaultIconColor,
  });

  final IconData icon;
  final int? capMinor;
  final int spentMinor;
  final double size;
  final double iconSize;
  final double strokeWidth;
  final Color? defaultIconColor;

  /// Returns the semantic progress color for [spentMinor] against [capMinor].
  static Color ringColorForUsage({
    required int spentMinor,
    required int capMinor,
    required AppColors colors,
    required Brightness brightness,
  }) {
    if (capMinor <= 0) return colors.primary;
    if (spentMinor > capMinor) return colors.loss;
    final ratio = spentMinor / capMinor;
    if (ratio >= 0.75) {
      return brightness == Brightness.dark
          ? const Color(0xFFFB923C)
          : const Color(0xFFEA580C);
    }
    if (ratio >= 0.50) {
      return brightness == Brightness.dark
          ? const Color(0xFFFACC15)
          : const Color(0xFFCA8A04);
    }
    return colors.gain;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasCap = capMinor != null && capMinor! > 0;

    if (!hasCap) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Icon(
            icon,
            size: iconSize,
            color: defaultIconColor ?? colors.primary,
          ),
        ),
      );
    }

    final safeSpent = spentMinor < 0 ? 0 : spentMinor;
    final progress = (safeSpent / capMinor!).clamp(0.0, 1.0);
    final ringColor = ringColorForUsage(
      spentMinor: safeSpent,
      capMinor: capMinor!,
      colors: colors,
      brightness: Theme.of(context).brightness,
    );
    final iconColor = safeSpent > capMinor!
        ? ringColor
        : (defaultIconColor ?? colors.primary);
    final usedPct = ((safeSpent * 100) / capMinor!).round();

    return Semantics(
      container: true,
      label: '$usedPct% of category budget cap used',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _CapRingPainter(
            progress: progress,
            trackColor: colors.outline,
            progressColor: ringColor,
            strokeWidth: strokeWidth,
          ),
          child: Center(
            child: Icon(
              icon,
              size: iconSize,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}

class _CapRingPainter extends CustomPainter {
  const _CapRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CapRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
