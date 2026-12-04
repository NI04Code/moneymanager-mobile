import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';

class HoldingSummaryTile extends StatelessWidget {
  const HoldingSummaryTile({
    super.key,
    required this.holding,
  });

  final AssetHoldingSummary holding;

  @override
  Widget build(BuildContext context) {
    final plColor = holding.unrealizedPlMinor >= 0
        ? AppTheme.profitColor
        : AppTheme.lossColor;
    final cur = holding.position.currency;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${holding.asset.ticker} · ${holding.accountName}',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  MoneyFormatter.formatMinorUnits(
                    holding.currentMarketValueMinor,
                    cur,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${holding.categoryName} · ${MoneyFormatter.formatDecimal(holding.position.unitsHeld, maxFractionDigits: 6)} units @ avg '
              '${MoneyFormatter.formatDecimal(holding.averageCostPerUnit, maxFractionDigits: 4)} $cur',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cost: ${MoneyFormatter.formatMinorUnits(holding.position.totalCostBasisMinor, cur)} · '
                  'Cash: ${MoneyFormatter.formatMinorUnits(holding.uninvestedCashMinor, cur)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  '${MoneyFormatter.formatMinorUnits(holding.unrealizedPlMinor, cur, showPlusSign: true)} '
                  '(${MoneyFormatter.formatDecimal(holding.unrealizedPlPercent, maxFractionDigits: 2, showPlusSign: true)}%)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: plColor,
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
