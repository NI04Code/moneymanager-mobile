import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';

class CategoryRollupHeaderCard extends StatelessWidget {
  const CategoryRollupHeaderCard({
    super.key,
    required this.rollup,
    this.monthlyIncomeMinor = 0,
  });

  final CategoryRollup rollup;
  final int monthlyIncomeMinor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isExpense = rollup.category.categoryType == CategoryType.expense;
    final isGain = rollup.unrealizedPlMinor >= 0;

    if (isExpense) {
      final cap = rollup.effectiveMonthlyBudgetCapMinor;
      final remaining = rollup.remainingMonthlyBudgetMinor;
      final usedPct = (cap != null && cap > 0)
          ? ((rollup.spentThisMonthMinor * 100) / cap).clamp(0, 999).toStringAsFixed(1)
          : null;

      return LedgerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  cap != null ? 'MONTHLY BUDGET CAP' : 'BUCKET BALANCE',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                if (usedPct != null)
                  LedgerBadge(
                    label: '$usedPct% used',
                    variant: (remaining ?? 0) < 0
                        ? LedgerBadgeVariant.loss
                        : LedgerBadgeVariant.neutral,
                    tabular: true,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            MoneyText(
              MoneyFormatter.formatMinorUnits(
                cap ?? rollup.totalValueMinor,
                rollup.baseCurrency,
              ),
              shrinkToFit: true,
              style: AppTypography.displayLgMobile(color: colors.onSurface),
            ),
            if (cap != null &&
                rollup.category.monthlyBudgetCapMinor != null &&
                rollup.category.budgetCapCurrency.toUpperCase() !=
                    rollup.baseCurrency.toUpperCase()) ...[
              const SizedBox(height: 2),
              MoneyText(
                'Actual: ${MoneyFormatter.formatMinorUnits(rollup.category.monthlyBudgetCapMinor!, rollup.category.budgetCapCurrency)}',
                shrinkToFit: true,
                style: AppTypography.labelSm(
                  color: colors.onSurfaceMuted,
                  tabular: true,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            _GridStats(
              topLeftLabel: 'Monthly Spent',
              topLeftValue: MoneyFormatter.formatMinorUnits(
                -rollup.spentThisMonthMinor,
                rollup.baseCurrency,
              ),
              topLeftColor: colors.loss,
              topRightLabel: 'Remaining Budget',
              topRightValue: remaining != null
                  ? MoneyFormatter.formatMinorUnits(
                      remaining,
                      rollup.baseCurrency,
                    )
                  : 'No Cap',
              topRightColor: (remaining ?? 0) < 0 ? colors.loss : colors.onSurface,
              bottomLeftLabel: 'Total Used Cash',
              bottomLeftValue: MoneyFormatter.formatMinorUnits(
                rollup.uninvestedCashMinor,
                rollup.baseCurrency,
              ),
              bottomLeftColor: colors.onSurface,
              bottomRightLabel: 'Folder Type',
              bottomRightValue: 'Expense',
              bottomRightColor: colors.onSurfaceMuted,
            ),
          ],
        ),
      );
    }

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TOTAL PORTFOLIO VALUE',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (rollup.totalInvestedMinor > 0) ...[
                const SizedBox(width: AppSpacing.xs),
                LedgerBadge(
                  label:
                      '${MoneyFormatter.formatDecimal(rollup.unrealizedPlPercent, maxFractionDigits: 2, showPlusSign: true)}%',
                  variant:
                      isGain ? LedgerBadgeVariant.gain : LedgerBadgeVariant.loss,
                  tabular: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoneyText(
            MoneyFormatter.formatMinorUnits(
              rollup.currentPortfolioValueMinor,
              rollup.baseCurrency,
            ),
            shrinkToFit: true,
            style: AppTypography.displayLgMobile(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          _GridStats(
            topLeftLabel: 'Buying Power',
            topLeftValue: MoneyFormatter.formatMinorUnits(
              rollup.uninvestedCashMinor,
              rollup.baseCurrency,
            ),
            topLeftColor: colors.onSurface,
            topRightLabel: 'Invested',
            topRightValue: MoneyFormatter.formatMinorUnits(
              rollup.totalInvestedMinor,
              rollup.baseCurrency,
            ),
            topRightColor: colors.onSurface,
            bottomLeftLabel: 'Unrealized P/L',
            bottomLeftValue:
                '${MoneyFormatter.formatMinorUnits(rollup.unrealizedPlMinor, rollup.baseCurrency, showPlusSign: true)} (${MoneyFormatter.formatDecimal(rollup.unrealizedPlPercent, maxFractionDigits: 2, showPlusSign: true)}%)',
            bottomLeftColor: isGain ? colors.gain : colors.loss,
            bottomRightLabel: 'Realized + Yield',
            bottomRightValue: MoneyFormatter.formatMinorUnits(
              rollup.realizedPlMinor + rollup.totalDividendsMinor,
              rollup.baseCurrency,
              showPlusSign: true,
            ),
            bottomRightColor:
                (rollup.realizedPlMinor + rollup.totalDividendsMinor) >= 0
                    ? colors.gain
                    : colors.loss,
          ),
        ],
      ),
    );
  }
}

class _GridStats extends StatelessWidget {
  const _GridStats({
    required this.topLeftLabel,
    required this.topLeftValue,
    required this.topLeftColor,
    required this.topRightLabel,
    required this.topRightValue,
    required this.topRightColor,
    required this.bottomLeftLabel,
    required this.bottomLeftValue,
    required this.bottomLeftColor,
    required this.bottomRightLabel,
    required this.bottomRightValue,
    required this.bottomRightColor,
  });

  final String topLeftLabel;
  final String topLeftValue;
  final Color topLeftColor;
  final String topRightLabel;
  final String topRightValue;
  final Color topRightColor;
  final String bottomLeftLabel;
  final String bottomLeftValue;
  final Color bottomLeftColor;
  final String bottomRightLabel;
  final String bottomRightValue;
  final Color bottomRightColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outline, width: 1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCell(
                  label: topLeftLabel,
                  value: topLeftValue,
                  valueColor: topLeftColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StatCell(
                  label: topRightLabel,
                  value: topRightValue,
                  valueColor: topRightColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _StatCell(
                  label: bottomLeftLabel,
                  value: bottomLeftValue,
                  valueColor: bottomLeftColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _StatCell(
                  label: bottomRightLabel,
                  value: bottomRightValue,
                  valueColor: bottomRightColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelSm(color: colors.onSurfaceMuted),
        ),
        const SizedBox(height: 2),
        MoneyText(
          value,
          shrinkToFit: true,
          style: AppTypography.bodySm(color: valueColor, tabular: true),
        ),
      ],
    );
  }
}
