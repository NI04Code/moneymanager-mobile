import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/categories/presentation/screens/category_explorer_screen.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/cash_flow_card.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/net_worth_summary_card.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/root_category_breakdown_list.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final rootsAsync = ref.watch(rootCategoryRollupsProvider);
    final cashFlowAsync = ref.watch(monthlyCashFlowProvider);
    final syncSummary = ref.watch(marketSyncStatusProvider).valueOrNull ??
        const MarketSyncSummary(state: MarketSyncState.idle);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(priceSyncServiceProvider).syncIfStale(
              force: true,
            ),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            rootsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text('Error loading net worth: $err'),
                ),
              ),
              data: (rollups) {
                var totalCash = 0;
                var totalPortfolio = 0;
                var missingFx = false;
                for (final r in rollups) {
                  totalCash += r.uninvestedCashMinor;
                  totalPortfolio += r.currentPortfolioValueMinor;
                  missingFx = missingFx || r.hasMissingFxRate;
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NetWorthSummaryCard(
                      baseCurrency: baseCurrency,
                      totalNetWorthMinor: totalCash + totalPortfolio,
                      totalCashMinor: totalCash,
                      totalPortfolioMinor: totalPortfolio,
                      syncSummary: syncSummary,
                      hasMissingFxRate: missingFx,
                      onManualSync: () => ref
                          .read(priceSyncServiceProvider)
                          .syncIfStale(force: true),
                    ),
                    const SizedBox(height: 12),
                    cashFlowAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (flow) => CashFlowCard(summary: flow),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Root Categories',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    RootCategoryBreakdownList(
                      rollups: rollups,
                      onSelectCategory: (rollup) {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CategoryExplorerScreen(
                              categoryId: rollup.category.id,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                );
              },
            ),
            if (cashFlowAsync is AsyncLoading && rootsAsync is AsyncLoading)
              CashFlowCard(
                summary: CashFlowSummary(
                  baseCurrency: baseCurrency,
                  totalInflowMinor: 0,
                  totalOutflowMinor: 0,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
