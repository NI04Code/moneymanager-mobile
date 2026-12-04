import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';

class NetWorthSummaryCard extends StatelessWidget {
  const NetWorthSummaryCard({
    super.key,
    required this.baseCurrency,
    required this.totalNetWorthMinor,
    required this.totalCashMinor,
    required this.totalPortfolioMinor,
    required this.syncSummary,
    required this.onManualSync,
    this.hasMissingFxRate = false,
  });

  final String baseCurrency;
  final int totalNetWorthMinor;
  final int totalCashMinor;
  final int totalPortfolioMinor;
  final MarketSyncSummary syncSummary;
  final VoidCallback onManualSync;
  final bool hasMissingFxRate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Net Worth ($baseCurrency)',
                  style: textTheme.titleSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                _SyncStatusChip(
                  summary: syncSummary,
                  onPressed: onManualSync,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              MoneyFormatter.formatMinorUnits(totalNetWorthMinor, baseCurrency),
              style: textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            if (hasMissingFxRate) ...[
              const SizedBox(height: 6),
              Text(
                'Some foreign balances await FX sync.',
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _MetricColumn(
                    label: 'Cash',
                    value: MoneyFormatter.formatMinorUnits(
                      totalCashMinor,
                      baseCurrency,
                    ),
                  ),
                ),
                Expanded(
                  child: _MetricColumn(
                    label: 'Investments',
                    value: MoneyFormatter.formatMinorUnits(
                      totalPortfolioMinor,
                      baseCurrency,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = Theme.of(context).colorScheme.onPrimaryContainer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(color: color.withAlpha(200)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _SyncStatusChip extends StatelessWidget {
  const _SyncStatusChip({
    required this.summary,
    required this.onPressed,
  });

  final MarketSyncSummary summary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (summary.state) {
      MarketSyncState.syncing => (Icons.sync, 'Syncing...'),
      MarketSyncState.offline => (Icons.cloud_off, 'Offline'),
      MarketSyncState.partialFailure => (Icons.warning_amber, 'Cached'),
      MarketSyncState.completed => (Icons.cloud_done, 'Synced'),
      MarketSyncState.idle => (Icons.refresh, 'Sync'),
    };
    return ActionChip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      onPressed: summary.state == MarketSyncState.syncing ? null : onPressed,
      visualDensity: VisualDensity.compact,
    );
  }
}
