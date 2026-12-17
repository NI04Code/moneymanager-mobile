import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';

/// Standard top bar shared across all primary tabs (`Overview`, `Categories`,
/// `Accounts`, `Analytics`) to guarantee uniform height, spacing, currency pill,
/// and Settings placement.
class AppTabHeader extends StatelessWidget {
  const AppTabHeader({
    super.key,
    required this.title,
    required this.baseCurrency,
    required this.onSelectCurrency,
    required this.onOpenSettings,
    this.supportedCurrencies = CurrencySpec.commonDisplayCurrencies,
    this.leading,
    this.workspaceLabel,
    this.onOpenWorkspaceDrawer,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final String baseCurrency;
  final ValueChanged<String> onSelectCurrency;
  final VoidCallback onOpenSettings;
  final List<String> supportedCurrencies;
  final Widget? leading;
  final String? workspaceLabel;
  final VoidCallback? onOpenWorkspaceDrawer;
  final List<Widget> actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final effectiveLeading = leading ??
        (onOpenWorkspaceDrawer != null
            ? Tooltip(
                message: 'Workspaces',
                child: InkWell(
                  onTap: onOpenWorkspaceDrawer,
                  borderRadius: BorderRadius.circular(AppRadius.regular),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.menu_rounded,
                      size: 22,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              )
            : null);

    final titleBlock = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.headlineMd(color: colors.onSurface),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (workspaceLabel != null)
          Text(
            workspaceLabel!,
            style: AppTypography.labelSm(color: colors.primary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(
          bottom: BorderSide(color: colors.outline, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Row(
              children: [
                if (effectiveLeading != null) ...[
                  effectiveLeading,
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: onOpenWorkspaceDrawer != null && workspaceLabel != null
                      ? GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onOpenWorkspaceDrawer,
                          child: titleBlock,
                        )
                      : titleBlock,
                ),
                const SizedBox(width: AppSpacing.sm),
                _AppCurrencyMenuPill(
                  baseCurrency: baseCurrency,
                  supportedCurrencies: supportedCurrencies,
                  onSelected: onSelectCurrency,
                ),
                const SizedBox(width: AppSpacing.xs),
                for (final action in actions) ...[
                  action,
                  const SizedBox(width: AppSpacing.xs),
                ],
                AppHeaderIconButton(
                  icon: Icons.settings_outlined,
                  tooltip: 'Settings',
                  onTap: onOpenSettings,
                ),
              ],
            ),
          ),
          if (bottom != null) ...[
            const SizedBox(height: AppSpacing.sm),
            bottom!,
          ],
        ],
      ),
    );
  }
}

class _AppCurrencyMenuPill extends StatelessWidget {
  const _AppCurrencyMenuPill({
    required this.baseCurrency,
    required this.supportedCurrencies,
    required this.onSelected,
  });

  final String baseCurrency;
  final List<String> supportedCurrencies;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return PopupMenuButton<String>(
      tooltip: 'Switch base currency',
      initialValue:
          supportedCurrencies.contains(baseCurrency) ? baseCurrency : null,
      onSelected: onSelected,
      itemBuilder: (_) => supportedCurrencies
          .map(
            (c) => PopupMenuItem<String>(
              value: c,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(c),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    CurrencySpec.of(c).symbol,
                    style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                  ),
                ],
              ),
            ),
          )
          .toList(growable: false),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(color: colors.outline, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              baseCurrency,
              style: AppTypography.labelSm(
                color: colors.onSurface,
                tabular: true,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.expand_more,
              size: 14,
              color: colors.onSurfaceMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Uniform `40x40` top-bar icon action matching [AppTabHeader].
class AppHeaderIconButton extends StatelessWidget {
  const AppHeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.regular),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.regular),
            border: Border.all(color: colors.outline, width: 1),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 18, color: colors.onSurfaceMuted),
              if (badgeCount > 0)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uniform `40px`-high top-bar chip button with icon and text label.
class AppHeaderChipButton extends StatelessWidget {
  const AppHeaderChipButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.regular),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(AppRadius.regular),
          border: Border.all(color: colors.outline, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: colors.primary),
            const SizedBox(width: 4),
            Text(
              label,
              style: AppTypography.labelSm(color: colors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}
