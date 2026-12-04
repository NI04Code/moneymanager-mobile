import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';

class CashFlowCard extends StatelessWidget {
  const CashFlowCard({
    super.key,
    required this.summary,
  });

  final CashFlowSummary summary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final netColor = summary.netCashFlowMinor >= 0
        ? AppTheme.profitColor
        : AppTheme.lossColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('This Month Cash Flow', style: textTheme.titleMedium),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _FlowTile(
                    label: 'Inflow',
                    amount: MoneyFormatter.formatMinorUnits(
                      summary.totalInflowMinor,
                      summary.baseCurrency,
                    ),
                    color: AppTheme.profitColor,
                  ),
                ),
                Expanded(
                  child: _FlowTile(
                    label: 'Outflow',
                    amount: MoneyFormatter.formatMinorUnits(
                      summary.totalOutflowMinor,
                      summary.baseCurrency,
                    ),
                    color: AppTheme.lossColor,
                  ),
                ),
                Expanded(
                  child: _FlowTile(
                    label: 'Net',
                    amount: MoneyFormatter.formatMinorUnits(
                      summary.netCashFlowMinor,
                      summary.baseCurrency,
                      showPlusSign: true,
                    ),
                    color: netColor,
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

class _FlowTile extends StatelessWidget {
  const _FlowTile({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.labelSmall),
        const SizedBox(height: 4),
        Text(
          amount,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: color,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
