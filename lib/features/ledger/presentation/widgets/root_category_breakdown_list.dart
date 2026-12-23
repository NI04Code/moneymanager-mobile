import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/category_icons.dart';
import 'package:moneymanager_mobile/core/theme/widgets/category_cap_icon.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';

class RootCategoryBreakdownList extends StatelessWidget {
  const RootCategoryBreakdownList({
    super.key,
    required this.rollups,
    required this.onSelectCategory,
    this.emptyMessage =
        'No categories yet. Open Categories to create Expense, Savings, or Investment buckets.',
  });

  final List<CategoryRollup> rollups;
  final ValueChanged<CategoryRollup> onSelectCategory;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (rollups.isEmpty) {
      return LedgerCard(
        child: Text(
          emptyMessage,
          style: AppTypography.bodySm(color: colors.onSurfaceMuted),
        ),
      );
    }

    return Column(
      children: rollups.asMap().entries.map((entry) {
        final index = entry.key;
        final rollup = entry.value;
        final isInvestment =
            rollup.category.categoryType == CategoryType.investment;
        final isExpense = rollup.category.categoryType == CategoryType.expense;
        final isGain = rollup.unrealizedPlMinor >= 0;
        final cap = rollup.effectiveMonthlyBudgetCapMinor;

        return Padding(
          padding: EdgeInsets.only(
            bottom: index == rollups.length - 1 ? 0 : AppSpacing.sm,
          ),
          child: LedgerCard(
            onTap: () => onSelectCategory(rollup),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CategoryCapIcon(
                      icon: resolveCategoryIcon(rollup.category.icon),
                      capMinor: isExpense ? cap : null,
                      spentMinor: rollup.spentThisMonthMinor,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        rollup.category.name,
                        style: AppTypography.titleMd(color: colors.onSurface),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: MoneyText(
                        MoneyFormatter.formatMinorUnits(
                          isInvestment
                              ? rollup.currentPortfolioValueMinor
                              : (isExpense
                                  ? rollup.spentThisMonthMinor
                                  : rollup.totalValueMinor),
                          rollup.baseCurrency,
                        ),
                        shrinkToFit: true,
                        textAlign: TextAlign.end,
                        style: AppTypography.titleMd(
                          color: colors.onSurface,
                          tabular: true,
                        ),
                      ),
                    ),
                    if (!isInvestment) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        Icons.chevron_right,
                        size: 18,
                        color: colors.onSurfaceMuted,
                      ),
                    ],
                  ],
                ),
                if (isInvestment) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            if (rollup.totalInvestedMinor > 0 ||
                                rollup.currentPortfolioValueMinor > 0 ||
                                (rollup.hasOpenPositions &&
                                    (!rollup.hasMissingFxRate ||
                                        rollup.unrealizedPlPercent !=
                                            Decimal.zero)))
                              LedgerBadge(
                                label:
                                    '${MoneyFormatter.formatDecimal(rollup.unrealizedPlPercent, maxFractionDigits: 2, showPlusSign: true)}% P/L',
                                variant: isGain
                                    ? LedgerBadgeVariant.gain
                                    : LedgerBadgeVariant.loss,
                                tabular: true,
                              )
                            else if (rollup.hasOpenPositions &&
                                rollup.hasMissingFxRate)
                              const LedgerBadge(
                                label: 'FX pending',
                                variant: LedgerBadgeVariant.neutral,
                              )
                            else
                              Flexible(
                                child: MoneyText(
                                  'Cash: ${MoneyFormatter.formatMinorUnits(rollup.uninvestedCashMinor, rollup.baseCurrency, showSymbol: false)}',
                                  style: AppTypography.bodySm(
                                    color: colors.onSurfaceMuted,
                                    tabular: true,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward,
                        size: 18,
                        color: colors.onSurfaceMuted,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      }).toList(growable: false),
    );
  }
}
