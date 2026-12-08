import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

enum LedgerBadgeVariant { gain, loss, warning, primary, neutral, numeric }

/// Compact status, semantic delta, or numeric count pill matching Stitch's
/// Minimalist Ledger badge specification.
class LedgerBadge extends StatelessWidget {
  const LedgerBadge({
    super.key,
    required this.label,
    this.variant = LedgerBadgeVariant.neutral,
    this.tabular = false,
  });

  final String label;
  final LedgerBadgeVariant variant;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (bg, fg, border) = switch (variant) {
      LedgerBadgeVariant.gain => (
          colors.gainContainer,
          colors.onGainContainer,
          null,
        ),
      LedgerBadgeVariant.loss => (
          colors.lossContainer,
          colors.onLossContainer,
          null,
        ),
      LedgerBadgeVariant.warning => (
          colors.warningContainer,
          colors.onWarningContainer,
          null,
        ),
      LedgerBadgeVariant.primary => (
          colors.primaryContainer,
          colors.onPrimaryContainer,
          null,
        ),
      LedgerBadgeVariant.neutral => (
          colors.surfaceSunken,
          colors.onSurfaceMuted,
          colors.outline,
        ),
      LedgerBadgeVariant.numeric => (
          colors.surfaceSunken,
          colors.onSurfaceMuted,
          null,
        ),
    };

    final hPad =
        variant == LedgerBadgeVariant.numeric ? AppSpacing.xs + 2 : AppSpacing.sm;
    final radius =
        variant == LedgerBadgeVariant.numeric ? AppRadius.xs : AppRadius.xs;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: border != null ? Border.all(color: border, width: 1) : null,
      ),
      child: Text(
        label,
        style: AppTypography.labelSm(color: fg, tabular: tabular),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Small 8px circular sync indicator dot.
class LedgerStatusDot extends StatelessWidget {
  const LedgerStatusDot({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
