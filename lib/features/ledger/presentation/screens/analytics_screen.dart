import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/app_tab_header.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/workspace_drawer.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_panels.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final timeframe = ref.watch(analyticsTimeframeProvider);
    final workspace = ref.watch(activeWorkspaceProvider);
    final dailyAsync = ref.watch(segregatedDailyAnalyticsProvider);
    final invAsync = ref.watch(segregatedInvestmentAnalyticsProvider);
    final hasRootDrawer = WorkspaceDrawerHost.hasHost(context);

    return Scaffold(
      drawer: hasRootDrawer
          ? null
          : WorkspaceDrawer(
              selectedWorkspace: workspace,
              onSelectWorkspace: (next) => switchWorkspace(ref, next),
            ),
      body: Builder(
        builder: (drawerCtx) => SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppTabHeader(
                title: 'Analytics',
                baseCurrency: baseCurrency,
                workspaceLabel: workspace.label,
                onOpenWorkspaceDrawer: () =>
                    WorkspaceDrawerHost.open(drawerCtx),
                onSelectCurrency: (next) => setBaseCurrencyAndSync(ref, next),
                onOpenSettings: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageMargin,
                    AppSpacing.md,
                    AppSpacing.pageMargin,
                    AppSpacing.xl,
                  ),
                  children: [
                    _AnalyticsTimeframeStrip(
                      selected: timeframe,
                      onChanged: (next) => ref
                          .read(analyticsTimeframeProvider.notifier)
                          .state = next,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AnimatedSwitcher(
                      duration: AppDurations.stateChange,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: KeyedSubtree(
                        key: ValueKey('${workspace.name}-${timeframe.name}'),
                        child: workspace == AppWorkspace.dailyExpenses
                          ? dailyAsync.when(
                              skipLoadingOnReload: true,
                              loading: () => const Padding(
                                padding: EdgeInsets.all(AppSpacing.xl),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              error: (e, _) => _AnalyticsErrorCard(error: e),
                              data: (summary) =>
                                  DailyAnalyticsPanel(summary: summary),
                            )
                          : invAsync.when(
                              skipLoadingOnReload: true,
                              loading: () => const Padding(
                                padding: EdgeInsets.all(AppSpacing.xl),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              error: (e, _) => _AnalyticsErrorCard(error: e),
                              data: (summary) =>
                                  InvestmentAnalyticsPanel(summary: summary),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _AnalyticsTimeframeStrip extends StatelessWidget {
  const _AnalyticsTimeframeStrip({
    required this.selected,
    required this.onChanged,
  });

  final AnalyticsTimeframe selected;
  final ValueChanged<AnalyticsTimeframe> onChanged;

  static const _options = [
    (value: AnalyticsTimeframe.oneWeek, label: '1W'),
    (value: AnalyticsTimeframe.oneMonth, label: '1M'),
    (value: AnalyticsTimeframe.sixMonths, label: '6M'),
    (value: AnalyticsTimeframe.oneYear, label: '1Y'),
    (value: AnalyticsTimeframe.fiveYears, label: '5Y'),
    (value: AnalyticsTimeframe.all, label: 'All'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.regular),
        border: Border.all(color: colors.outline, width: 1),
      ),
      child: Row(
        children: _options.map((opt) {
          final isSelected = opt.value == selected;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(opt.value),
              child: AnimatedContainer(
                duration: AppDurations.stateChange,
                curve: Curves.easeOut,
                constraints: const BoxConstraints(minHeight: 36),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected
                      ? colors.surfaceElevated
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: isSelected
                      ? Border.all(color: colors.outline, width: 1)
                      : null,
                ),
                child: Text(
                  opt.label,
                  style: AppTypography.labelSm(
                    color: isSelected ? colors.primary : colors.onSurfaceMuted,
                    tabular: true,
                  ).copyWith(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

class _AnalyticsErrorCard extends StatelessWidget {
  const _AnalyticsErrorCard({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.pageMargin),
        child: LedgerCard(
          child: Text(
            'Error loading analytics: $error',
            style: AppTypography.bodySm(color: colors.loss),
          ),
        ),
      ),
    );
  }
}
