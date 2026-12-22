import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/workspace_drawer.dart';
import 'package:moneymanager_mobile/features/accounts/presentation/screens/accounts_and_tools_screen.dart';
import 'package:moneymanager_mobile/features/categories/presentation/screens/category_explorer_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/analytics_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/dashboard_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/fast_transaction_sheet.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final Set<int> _activatedTabs = <int>{0};

  static const _screens = <Widget>[
    DashboardScreen(),
    CategoryExplorerScreen(),
    AccountsAndToolsScreen(),
    AnalyticsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final selectedIndex = ref.watch(homeTabIndexProvider);
    _activatedTabs.add(selectedIndex);
    final activeWorkspace = ref.watch(activeWorkspaceProvider);
    final colors = context.appColors;

    return WorkspaceDrawerHost(
      openDrawer: () => _scaffoldKey.currentState?.openDrawer(),
      child: Scaffold(
        key: _scaffoldKey,
        drawerEdgeDragWidth: 36,
        drawer: WorkspaceDrawer(
          selectedWorkspace: activeWorkspace,
          onSelectWorkspace: (next) => switchWorkspace(ref, next),
        ),
        body: IndexedStack(
          index: selectedIndex,
          children: List<Widget>.generate(_screens.length, (index) {
            if (_activatedTabs.contains(index)) {
              return _screens[index];
            }
            return const SizedBox.shrink();
          }),
        ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          border: Border(top: BorderSide(color: colors.outline, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _NavDestinationItem(
                    label: 'Overview',
                    icon: Icons.dashboard_outlined,
                    selectedIcon: Icons.dashboard,
                    selected: selectedIndex == 0,
                    onTap: () =>
                        ref.read(homeTabIndexProvider.notifier).state = 0,
                  ),
                ),
                Expanded(
                  child: _NavDestinationItem(
                    label: 'Categories',
                    icon: Icons.account_tree_outlined,
                    selectedIcon: Icons.account_tree,
                    selected: selectedIndex == 1,
                    onTap: () =>
                        ref.read(homeTabIndexProvider.notifier).state = 1,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                  child: _RecordPillButton(
                    onPressed: () => FastTransactionSheet.show(context),
                  ),
                ),
                Expanded(
                  child: _NavDestinationItem(
                    label: 'Accounts',
                    icon: Icons.account_balance_wallet_outlined,
                    selectedIcon: Icons.account_balance_wallet,
                    selected: selectedIndex == 2,
                    onTap: () =>
                        ref.read(homeTabIndexProvider.notifier).state = 2,
                  ),
                ),
                Expanded(
                  child: _NavDestinationItem(
                    label: 'Analytics',
                    icon: Icons.pie_chart_outline,
                    selectedIcon: Icons.pie_chart,
                    selected: selectedIndex == 3,
                    onTap: () =>
                        ref.read(homeTabIndexProvider.notifier).state = 3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _NavDestinationItem extends StatelessWidget {
  const _NavDestinationItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fg = selected ? colors.primary : colors.onSurfaceMuted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.regular),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? selectedIcon : icon, size: 20, color: fg),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelSm(color: fg).copyWith(
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordPillButton extends StatelessWidget {
  const _RecordPillButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Material(
      color: colors.primary,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.full),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 18, color: colors.onPrimary),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  'Record',
                  style: AppTypography.labelLg(color: colors.onPrimary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
