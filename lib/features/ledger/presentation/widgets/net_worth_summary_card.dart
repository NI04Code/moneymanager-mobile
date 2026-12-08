import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';

/// Hero summary card for the Daily workspace matching Stitch's
/// `Executive Overview Dashboard` (Available Daily Cash + Carry-Over + Monthly Flow).
class DailyCashHeroCard extends StatelessWidget {
  const DailyCashHeroCard({
    super.key,
    required this.baseCurrency,
    required this.availableDailyCashMinor,
    required this.carriedOverMinor,
    required this.prevMonthShortName,
    required this.monthlyInflowMinor,
    required this.monthlyOutflowMinor,
    this.isPrivate = false,
    this.onTogglePrivacy,
  });

  final String baseCurrency;
  final int availableDailyCashMinor;
  final int carriedOverMinor;
  final String prevMonthShortName;
  final int monthlyInflowMinor;
  final int monthlyOutflowMinor;
  final bool isPrivate;
  final VoidCallback? onTogglePrivacy;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final netMonth = monthlyInflowMinor - monthlyOutflowMinor;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Daily Cash',
                style: AppTypography.labelLg(color: colors.onSurfaceMuted),
              ),
              if (onTogglePrivacy != null)
                Tooltip(
                  message: isPrivate ? 'Show balances' : 'Hide balances',
                  child: InkWell(
                    onTap: onTogglePrivacy,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceSunken,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(color: colors.outline, width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPrivate
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 14,
                            color: colors.onSurfaceMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isPrivate ? 'Show' : 'Hide',
                            style: AppTypography.labelSm(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          MoneyText(
            MoneyFormatter.formatMinorUnits(availableDailyCashMinor, baseCurrency),
            style: AppTypography.displayLgMobile(
              color: availableDailyCashMinor < 0
                  ? colors.loss
                  : colors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceSunken,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: colors.outline, width: 1),
              ),
              child: MoneyText(
                'Includes ${MoneyFormatter.formatMinorUnits(carriedOverMinor, baseCurrency)} carried over from $prevMonthShortName',
                style: AppTypography.labelSm(
                  color: colors.onSurfaceMuted,
                  tabular: true,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _HairlineMetricCell(
                      label: 'Monthly Inflow',
                      value: MoneyFormatter.formatMinorUnits(
                        monthlyInflowMinor,
                        baseCurrency,
                        showSymbol: false,
                        showPlusSign: true,
                      ),
                      valueColor: colors.gain,
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: _HairlineMetricCell(
                        label: 'Monthly Outflow',
                        value: MoneyFormatter.formatMinorUnits(
                          -monthlyOutflowMinor.abs(),
                          baseCurrency,
                          showSymbol: false,
                        ),
                        valueColor: colors.loss,
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: _HairlineMetricCell(
                        label: 'Net This Month',
                        value: MoneyFormatter.formatMinorUnits(
                          netMonth,
                          baseCurrency,
                          showSymbol: false,
                          showPlusSign: true,
                        ),
                        valueColor: netMonth >= 0 ? colors.gain : colors.loss,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Transfers excluded from inflow and outflow totals',
            style: AppTypography.labelSm(color: colors.onSurfaceMuted),
          ),
        ],
      ),
    );
  }
}

/// Hero summary card for the Daily Expenses scope (Income, Expense & Budget).
class DailyExpensesHeroCard extends StatelessWidget {
  const DailyExpensesHeroCard({
    super.key,
    required this.monthLabel,
    required this.baseCurrency,
    required this.incomeMinor,
    required this.expenseMinor,
    required this.totalBudgetMinor,
  });

  final String monthLabel;
  final String baseCurrency;
  final int incomeMinor;
  final int expenseMinor;
  final int totalBudgetMinor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasBudget = totalBudgetMinor > 0;
    final remainingMinor =
        hasBudget ? (totalBudgetMinor - expenseMinor) : (incomeMinor - expenseMinor);
    final usedPercent = hasBudget
        ? DecimalMath.computeReturnPercent(
            profitLossMinor: expenseMinor,
            costBasisMinor: totalBudgetMinor,
          )
        : Decimal.zero;
    final ratio = hasBudget && totalBudgetMinor > 0
        ? ((expenseMinor / totalBudgetMinor).clamp(0.0, 1.0))
        : 0.0;
    final isOverBudget = hasBudget && expenseMinor > totalBudgetMinor;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  hasBudget
                      ? 'Remaining Budget ($monthLabel)'
                      : 'Net Cashflow ($monthLabel)',
                  style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hasBudget)
                LedgerBadge(
                  label:
                      '${MoneyFormatter.formatDecimal(usedPercent, maxFractionDigits: 1)}% spent',
                  variant: isOverBudget
                      ? LedgerBadgeVariant.loss
                      : LedgerBadgeVariant.neutral,
                  tabular: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoneyText(
            MoneyFormatter.formatMinorUnits(remainingMinor, baseCurrency),
            style: AppTypography.displayLgMobile(
              color: isOverBudget ? colors.loss : colors.onSurface,
            ),
          ),
          if (hasBudget) ...[
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.full),
              child: Container(
                height: 8,
                color: colors.surfaceSunken,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: ratio,
                  child: Container(
                    color: isOverBudget ? colors.loss : colors.primary,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _HairlineMetricCell(
                      label: 'Income',
                      value: MoneyFormatter.formatMinorUnits(
                        incomeMinor,
                        baseCurrency,
                        showSymbol: false,
                        showPlusSign: true,
                      ),
                      valueColor: colors.gain,
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: _HairlineMetricCell(
                        label: 'Expense',
                        value: MoneyFormatter.formatMinorUnits(
                          -expenseMinor.abs(),
                          baseCurrency,
                          showSymbol: false,
                        ),
                        valueColor: colors.loss,
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: _HairlineMetricCell(
                        label: hasBudget ? 'Total Budget' : 'Net',
                        value: MoneyFormatter.formatMinorUnits(
                          hasBudget
                              ? totalBudgetMinor
                              : (incomeMinor - expenseMinor),
                          baseCurrency,
                          showSymbol: false,
                          showPlusSign: !hasBudget,
                        ),
                        valueColor: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hero summary card for the Investments scope (Portfolio Value, Invested, Buying Power, Unrealized P/L).
class InvestmentPortfolioHeroCard extends StatelessWidget {
  const InvestmentPortfolioHeroCard({
    super.key,
    required this.baseCurrency,
    required this.buyingPowerMinor,
    required this.marketValueMinor,
    this.investedCostBasisMinor = 0,
    required this.totalPlMinor,
    required this.plPercent,
    this.hasMissingFxRate = false,
    this.isPrivate = false,
    this.onTogglePrivacy,
  });

  final String baseCurrency;
  final int buyingPowerMinor;
  final int marketValueMinor;
  final int investedCostBasisMinor;
  final int totalPlMinor;
  final Decimal plPercent;
  final bool hasMissingFxRate;
  final bool isPrivate;
  final VoidCallback? onTogglePrivacy;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final totalPortfolio = buyingPowerMinor + marketValueMinor;
    final isGain = totalPlMinor >= 0;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Portfolio Value',
                style: AppTypography.labelLg(color: colors.onSurfaceMuted),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LedgerBadge(
                    label:
                        '${MoneyFormatter.formatDecimal(plPercent, maxFractionDigits: 1, showPlusSign: true)}% P/L',
                    variant: isGain
                        ? LedgerBadgeVariant.gain
                        : LedgerBadgeVariant.loss,
                    tabular: true,
                  ),
                  if (onTogglePrivacy != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Tooltip(
                      message: isPrivate ? 'Show balances' : 'Hide balances',
                      child: InkWell(
                        onTap: onTogglePrivacy,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: colors.surfaceSunken,
                            borderRadius:
                                BorderRadius.circular(AppRadius.sm),
                            border: Border.all(color: colors.outline, width: 1),
                          ),
                          child: Icon(
                            isPrivate
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 14,
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoneyText(
            MoneyFormatter.formatMinorUnits(totalPortfolio, baseCurrency),
            style: AppTypography.displayLgMobile(color: colors.onSurface),
          ),
          if (hasMissingFxRate) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Some foreign balances await FX sync.',
              style: AppTypography.labelSm(color: colors.warning),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _HairlineMetricCell(
                      label: 'Invested',
                      value: MoneyFormatter.formatMinorUnits(
                        investedCostBasisMinor,
                        baseCurrency,
                        showSymbol: false,
                      ),
                      valueColor: colors.onSurface,
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: _HairlineMetricCell(
                        label: 'Buying Power',
                        value: MoneyFormatter.formatMinorUnits(
                          buyingPowerMinor,
                          baseCurrency,
                          showSymbol: false,
                        ),
                        valueColor: colors.onSurface,
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: _HairlineMetricCell(
                        label: 'Unrealized P/L',
                        value: MoneyFormatter.formatMinorUnits(
                          totalPlMinor,
                          baseCurrency,
                          showSymbol: false,
                          showPlusSign: true,
                        ),
                        valueColor: isGain ? colors.gain : colors.loss,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HairlineMetricCell extends StatelessWidget {
  const _HairlineMetricCell({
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.labelSm(color: colors.onSurfaceMuted),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        MoneyText(
          value,
          style: AppTypography.bodySm(color: valueColor, tabular: true),
        ),
      ],
    );
  }
}
