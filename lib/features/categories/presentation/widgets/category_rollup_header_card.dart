import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';

class CategoryRollupHeaderCard extends StatelessWidget {
  const CategoryRollupHeaderCard({
    super.key,
    required this.rollup,
  });

  final CategoryRollup rollup;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final plColor = rollup.unrealizedPlMinor >= 0
        ? AppTheme.profitColor
        : AppTheme.lossColor;
    final realizedColor = rollup.realizedPlMinor >= 0
        ? AppTheme.profitColor
        : AppTheme.lossColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Total Value (${rollup.baseCurrency})',
              style: textTheme.labelMedium,
            ),
            const SizedBox(height: 4),
            Text(
              MoneyFormatter.formatMinorUnits(
                rollup.totalValueMinor,
                rollup.baseCurrency,
              ),
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                _StatItem(
                  label: 'Uninvested Cash',
                  value: MoneyFormatter.formatMinorUnits(
                    rollup.uninvestedCashMinor,
                    rollup.baseCurrency,
                  ),
                ),
                _StatItem(
                  label: 'Invested (Cost Basis)',
                  value: MoneyFormatter.formatMinorUnits(
                    rollup.totalInvestedMinor,
                    rollup.baseCurrency,
                  ),
                ),
                _StatItem(
                  label: 'Portfolio Value',
                  value: MoneyFormatter.formatMinorUnits(
                    rollup.currentPortfolioValueMinor,
                    rollup.baseCurrency,
                  ),
                ),
                _StatItem(
                  label: 'Unrealized P/L',
                  value:
                      '${MoneyFormatter.formatMinorUnits(rollup.unrealizedPlMinor, rollup.baseCurrency, showPlusSign: true)} '
                      '(${MoneyFormatter.formatDecimal(rollup.unrealizedPlPercent, maxFractionDigits: 2, showPlusSign: true)}%)',
                  valueColor: plColor,
                ),
                _StatItem(
                  label: 'Realized P/L',
                  value: MoneyFormatter.formatMinorUnits(
                    rollup.realizedPlMinor,
                    rollup.baseCurrency,
                    showPlusSign: true,
                  ),
                  valueColor: realizedColor,
                ),
                _StatItem(
                  label: 'Dividends / Yield',
                  value: MoneyFormatter.formatMinorUnits(
                    rollup.totalDividendsMinor,
                    rollup.baseCurrency,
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

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SizedBox(
      width: 155,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
