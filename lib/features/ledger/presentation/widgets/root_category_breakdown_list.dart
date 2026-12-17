import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/category_icons.dart';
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
        final isGain = rollup.unrealizedPlMinor >= 0;
        final cap = rollup.effectiveMonthlyBudgetCapMinor;
        final remaining = rollup.remainingMonthlyBudgetMinor;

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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(
                      resolveCategoryIcon(rollup.category.icon),
                      size: 18,
                      color: colors.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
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
                      constraints: const BoxConstraints(maxWidth: 185),
                      child: MoneyText(
                        MoneyFormatter.formatMinorUnits(
                          isInvestment
                              ? rollup.currentPortfolioValueMinor
                              : (rollup.category.categoryType ==
                                      CategoryType.expense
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
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          LedgerBadge(
                            label: _badgeLabel(rollup.category.categoryType),
                            variant: LedgerBadgeVariant.neutral,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          if (isInvestment &&
                              (rollup.totalInvestedMinor > 0 ||
                                  rollup.currentPortfolioValueMinor > 0 ||
                                  (rollup.hasOpenPositions &&
                                      (!rollup.hasMissingFxRate ||
                                          rollup.unrealizedPlPercent !=
                                              Decimal.zero))))
                            LedgerBadge(
                              label:
                                  '${MoneyFormatter.formatDecimal(rollup.unrealizedPlPercent, maxFractionDigits: 1, showPlusSign: true)}% P/L',
                              variant: isGain
                                  ? LedgerBadgeVariant.gain
                                  : LedgerBadgeVariant.loss,
                              tabular: true,
                            )
                          else if (isInvestment &&
                              rollup.hasOpenPositions &&
                              rollup.hasMissingFxRate)
                            const LedgerBadge(
                              label: 'FX pending',
                              variant: LedgerBadgeVariant.neutral,
                            )
                          else if (isInvestment)
                            Flexible(
                              child: MoneyText(
                                'Cash: ${MoneyFormatter.formatMinorUnits(rollup.uninvestedCashMinor, rollup.baseCurrency, showSymbol: false)}',
                                style: AppTypography.bodySm(
                                  color: colors.onSurfaceMuted,
                                  tabular: true,
                                ),
                              ),
                            )
                          else if (cap != null && remaining != null)
                            Flexible(
                              child: MoneyText(
                                'Left: ${MoneyFormatter.formatMinorUnits(remaining, rollup.baseCurrency, showSymbol: false)}',
                                style: AppTypography.bodySm(
                                  color: remaining < 0
                                      ? colors.loss
                                      : colors.onSurfaceMuted,
                                  tabular: true,
                                ),
                              ),
                            )
                          else
                            Flexible(
                              child: MoneyText(
                                rollup.category.categoryType ==
                                        CategoryType.expense
                                    ? 'Incl. subcategories'
                                    : 'Bal: ${MoneyFormatter.formatMinorUnits(rollup.totalValueMinor, rollup.baseCurrency, showSymbol: false)}',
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
            ),
          ),
        );
      }).toList(growable: false),
    );
  }

  String _badgeLabel(CategoryType type) {
    return switch (type) {
      CategoryType.expense => 'Expense',
      CategoryType.savings => 'Reserve',
      CategoryType.investment => 'Portfolio',
    };
  }
}
