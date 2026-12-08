import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

enum LedgerCardVariant { elevated, sunken }

/// Swiss-typographic card container using tonal layering and `1px` hairline
/// outlines with zero drop shadows.
class LedgerCard extends StatelessWidget {
  const LedgerCard({
    super.key,
    required this.child,
    this.variant = LedgerCardVariant.elevated,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius = AppRadius.lg,
    this.onTap,
  });

  final Widget child;
  final LedgerCardVariant variant;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bg = switch (variant) {
      LedgerCardVariant.elevated => colors.surfaceElevated,
      LedgerCardVariant.sunken => colors.surfaceSunken,
    };
    final radius = BorderRadius.circular(borderRadius);

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.outline, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}
