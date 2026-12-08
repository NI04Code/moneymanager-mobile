import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_panels.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final timeframe = ref.watch(analyticsTimeframeProvider);
    final scope = ref.watch(analyticsScopeProvider);
    final dailyAsync = ref.watch(segregatedDailyAnalyticsProvider);
    final invAsync = ref.watch(segregatedInvestmentAnalyticsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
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
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Segregated Insights',
                              style: AppTypography.labelSm(
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                            Text(
                              'Analytics',
                              style: AppTypography.headlineMd(
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        child: LedgerSegmentedControl<AnalyticsTimeframe>(
                          options: const [
                            LedgerSegmentOption(
                              value: AnalyticsTimeframe.sixMonths,
                              label: '6M',
                            ),
                            LedgerSegmentOption(
                              value: AnalyticsTimeframe.oneYear,
                              label: '1Y',
                            ),
                            LedgerSegmentOption(
                              value: AnalyticsTimeframe.all,
                              label: 'ALL',
                            ),
                          ],
                          selected: timeframe,
                          onChanged: (next) => ref
                              .read(analyticsTimeframeProvider.notifier)
                              .state = next,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Tooltip(
                        message: 'Settings',
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SettingsScreen(),
                            ),
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.regular),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: colors.surfaceElevated,
                              borderRadius: BorderRadius.circular(
                                AppRadius.regular,
                              ),
                              border: Border.all(
                                color: colors.outline,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.settings_outlined,
                              size: 18,
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerSegmentedControl<AnalyticsScope>(
                    options: const [
                      LedgerSegmentOption(
                        value: AnalyticsScope.cashflow,
                        label: 'Daily Analytics',
                      ),
                      LedgerSegmentOption(
                        value: AnalyticsScope.investments,
                        label: 'Investment Analytics',
                      ),
                    ],
                    selected: scope,
                    onChanged: (next) =>
                        ref.read(analyticsScopeProvider.notifier).state = next,
                  ),
                ],
              ),
            ),
            Expanded(
              child: scope == AnalyticsScope.cashflow
                  ? dailyAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => _AnalyticsErrorCard(error: e),
                      data: (summary) => ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageMargin,
                          AppSpacing.lg,
                          AppSpacing.pageMargin,
                          AppSpacing.xl,
                        ),
                        children: [DailyAnalyticsPanel(summary: summary)],
                      ),
                    )
                  : invAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, _) => _AnalyticsErrorCard(error: e),
                      data: (summary) => ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pageMargin,
                          AppSpacing.lg,
                          AppSpacing.pageMargin,
                          AppSpacing.xl,
                        ),
                        children: [InvestmentAnalyticsPanel(summary: summary)],
                      ),
                    ),
            ),
          ],
        ),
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
