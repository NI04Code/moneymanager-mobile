import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';

class RootCategoryBreakdownList extends StatelessWidget {
  const RootCategoryBreakdownList({
    super.key,
    required this.rollups,
    required this.onSelectCategory,
  });

  final List<CategoryRollup> rollups;
  final ValueChanged<CategoryRollup> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    if (rollups.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No root categories yet. Open the Categories tab to create Expense, Savings, or Investment roots.',
          ),
        ),
      );
    }

    return Column(
      children: rollups.map((rollup) {
        final isInvestment =
            rollup.category.categoryType == CategoryType.investment;
        final plColor = rollup.unrealizedPlMinor >= 0
            ? AppTheme.profitColor
            : AppTheme.lossColor;

        return Card(
          child: ListTile(
            leading: CircleAvatar(
              child: Icon(_iconForType(rollup.category.categoryType)),
            ),
            title: Text(rollup.category.name),
            subtitle: Text(
              isInvestment
                  ? 'Cash: ${MoneyFormatter.formatMinorUnits(rollup.uninvestedCashMinor, rollup.baseCurrency)} · '
                      'Assets: ${MoneyFormatter.formatMinorUnits(rollup.currentPortfolioValueMinor, rollup.baseCurrency)}'
                  : 'Type: ${rollup.category.categoryType.dbValue}',
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  MoneyFormatter.formatMinorUnits(
                    rollup.totalValueMinor,
                    rollup.baseCurrency,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (isInvestment && rollup.totalInvestedMinor > 0)
                  Text(
                    '${MoneyFormatter.formatMinorUnits(rollup.unrealizedPlMinor, rollup.baseCurrency, showPlusSign: true)} '
                    '(${MoneyFormatter.formatDecimal(rollup.unrealizedPlPercent, maxFractionDigits: 2, showPlusSign: true)}%)',
                    style: TextStyle(fontSize: 12, color: plColor),
                  ),
              ],
            ),
            onTap: () => onSelectCategory(rollup),
          ),
        );
      }).toList(growable: false),
    );
  }

  IconData _iconForType(CategoryType type) {
    return switch (type) {
      CategoryType.expense => Icons.receipt_long,
      CategoryType.savings => Icons.savings,
      CategoryType.investment => Icons.trending_up,
    };
  }
}
