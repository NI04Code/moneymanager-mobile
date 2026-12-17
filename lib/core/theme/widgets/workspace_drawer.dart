import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/workspace/app_workspace.dart';

/// Inherited coordinator allowing any primary tab header to open the root
/// [HomeShell] drawer (or falling back to the nearest [Scaffold] drawer when a
/// screen is rendered standalone).
class WorkspaceDrawerHost extends InheritedWidget {
  const WorkspaceDrawerHost({
    super.key,
    required this.openDrawer,
    required super.child,
  });

  final VoidCallback openDrawer;

  static bool hasHost(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<WorkspaceDrawerHost>() !=
        null;
  }

  static void open(BuildContext context) {
    final host =
        context.dependOnInheritedWidgetOfExactType<WorkspaceDrawerHost>();
    if (host != null) {
      host.openDrawer();
      return;
    }
    Scaffold.maybeOf(context)?.openDrawer();
  }

  @override
  bool updateShouldNotify(covariant WorkspaceDrawerHost oldWidget) {
    return openDrawer != oldWidget.openDrawer;
  }
}

/// Smooth left navigation drawer for switching between [AppWorkspace] modes.
class WorkspaceDrawer extends StatelessWidget {
  const WorkspaceDrawer({
    super.key,
    required this.selectedWorkspace,
    required this.onSelectWorkspace,
  });

  final AppWorkspace selectedWorkspace;
  final ValueChanged<AppWorkspace> onSelectWorkspace;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Drawer(
      width: 304,
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(
          right: Radius.circular(AppRadius.xl),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageMargin,
            AppSpacing.md,
            AppSpacing.pageMargin,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select',
                          style: AppTypography.labelSm(color: colors.primary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Workspace',
                          style: AppTypography.headlineMd(
                            color: colors.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close menu',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Divider(height: 1, thickness: 1, color: colors.outline),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: ListView.separated(
                  itemCount: AppWorkspace.values.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final workspace = AppWorkspace.values[index];
                    final isSelected = workspace == selectedWorkspace;
                    return _WorkspaceDrawerTile(
                      workspace: workspace,
                      selected: isSelected,
                      onTap: () {
                        Navigator.of(context).pop();
                        onSelectWorkspace(workspace);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceDrawerTile extends StatelessWidget {
  const _WorkspaceDrawerTile({
    required this.workspace,
    required this.selected,
    required this.onTap,
  });

  final AppWorkspace workspace;
  final bool selected;
  final VoidCallback onTap;

  IconData _iconFor(AppWorkspace ws) => switch (ws) {
        AppWorkspace.dailyExpenses => Icons.account_balance_wallet_outlined,
        AppWorkspace.investments => Icons.trending_up_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AnimatedContainer(
          duration: AppDurations.stateChange,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withValues(alpha: 0.12)
                : colors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: selected ? colors.primary : colors.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: AppDurations.stateChange,
                curve: Curves.easeOutCubic,
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? colors.primary : colors.surfaceSunken,
                  borderRadius: BorderRadius.circular(AppRadius.regular),
                ),
                child: Icon(
                  _iconFor(workspace),
                  size: 20,
                  color: selected ? colors.surface : colors.onSurfaceMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      workspace.label,
                      style: AppTypography.bodyMd(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      workspace.subtitle,
                      style: AppTypography.labelSm(
                        color: colors.onSurfaceMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AnimatedOpacity(
                duration: AppDurations.stateChange,
                opacity: selected ? 1.0 : 0.0,
                child: Icon(
                  Icons.check_circle_rounded,
                  size: 18,
                  color: colors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
