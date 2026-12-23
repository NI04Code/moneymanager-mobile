import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/theme/account_icons.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/converted_money_text.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/net_worth_summary_card.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/root_category_breakdown_list.dart';

class DailyOverviewBody extends StatelessWidget {
  const DailyOverviewBody({
    super.key,
    required this.baseCurrency,
    this.fxTable,
    required this.selectedMonth,
    required this.isPrivate,
    required this.onTogglePrivacy,
    required this.periodSummary,
    required this.dailyAccounts,
    required this.expenseRollups,
    required this.transactions,
    required this.accountNames,
    required this.categoryNames,
    required this.onManageAccounts,
    required this.onExploreCategories,
    required this.onSelectCategory,
    required this.onOpenHistory,
    this.onTapTransaction,
    required this.onEditTransaction,
    required this.onDeleteTransaction,
  });

  final String baseCurrency;
  final FxRateTable? fxTable;
  final DateTime selectedMonth;
  final bool isPrivate;
  final VoidCallback onTogglePrivacy;
  final DailyCashFlowSummary periodSummary;
  final List<AccountWithBalance> dailyAccounts;
  final List<CategoryRollup> expenseRollups;
  final List<LedgerTransaction> transactions;
  final Map<String, String> accountNames;
  final Map<String, String> categoryNames;
  final VoidCallback onManageAccounts;
  final VoidCallback onExploreCategories;
  final ValueChanged<CategoryRollup> onSelectCategory;
  final VoidCallback onOpenHistory;
  final ValueChanged<LedgerTransaction>? onTapTransaction;
  final ValueChanged<LedgerTransaction> onEditTransaction;
  final ValueChanged<LedgerTransaction> onDeleteTransaction;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final prevMonth = DateTime.utc(selectedMonth.year, selectedMonth.month - 1, 1);
    final prevShort = DateFormat('MMM').format(prevMonth);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DailyCashHeroCard(
          baseCurrency: baseCurrency,
          availableDailyCashMinor: periodSummary.availableDailyCashMinor,
          carriedOverMinor: periodSummary.carriedOverMinor,
          prevMonthShortName: prevShort,
          monthlyInflowMinor: periodSummary.monthlyInflowMinor,
          monthlyOutflowMinor: periodSummary.monthlyOutflowMinor,
          isPrivate: isPrivate,
          onTogglePrivacy: onTogglePrivacy,
        ),
        const SizedBox(height: AppSpacing.section),
        _SectionRowHeader(
          title: 'Daily Accounts',
          actionLabel: 'Manage',
          onAction: onManageAccounts,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (dailyAccounts.isEmpty)
          LedgerCard(
            child: Text(
              'No Daily accounts yet. Add one in Accounts.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          )
        else
          SizedBox(
            height: dailyAccounts.any(
              (a) =>
                  a.account.currency.toUpperCase() !=
                  baseCurrency.toUpperCase(),
            )
                ? 94
                : 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: dailyAccounts.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, idx) {
                final item = dailyAccounts[idx];
                return SizedBox(
                  width: 168,
                  child: LedgerCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    onTap: onManageAccounts,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Icon(
                              resolveAccountSubtypeIcon(
                                item.account.subtype.dbValue,
                              ),
                              size: 16,
                              color: colors.onSurfaceMuted,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                item.account.name,
                                style: AppTypography.labelLg(
                                  color: colors.onSurfaceMuted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        ConvertedMoneyText(
                          amountMinor: item.cashBalanceMinor,
                          nativeCurrency: item.account.currency,
                          baseCurrency: baseCurrency,
                          fxTable: fxTable,
                          shrinkToFit: true,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          primaryStyle: AppTypography.titleMd(
                            color: item.cashBalanceMinor < 0
                                ? colors.loss
                                : colors.onSurface,
                            tabular: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: AppSpacing.section),
        _SectionRowHeader(
          title: 'Top Expense Categories',
          actionLabel: 'Explore tree',
          onAction: onExploreCategories,
        ),
        const SizedBox(height: AppSpacing.sm),
        RootCategoryBreakdownList(
          rollups: expenseRollups
              .where((r) => r.category.categoryType == CategoryType.expense)
              .toList()
            ..sort(
              (a, b) => b.spentThisMonthMinor.compareTo(a.spentThisMonthMinor),
            ),
          onSelectCategory: onSelectCategory,
          emptyMessage: 'No expense categories yet.',
        ),
        const SizedBox(height: AppSpacing.section),
        _SectionRowHeader(
          title: 'Recent Records',
          actionLabel: 'History',
          onAction: onOpenHistory,
          trailingIcon: Icons.arrow_forward,
        ),
        const SizedBox(height: AppSpacing.sm),
        if (transactions.isEmpty)
          LedgerCard(
            child: Text(
              'No Daily ledger records in this month yet.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          )
        else
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < transactions.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.outline),
                  LedgerTransactionTile(
                    transaction: transactions[i],
                    baseCurrency: baseCurrency,
                    fxTable: fxTable,
                    accountNames: accountNames,
                    categoryNames: categoryNames,
                    showDate: true,
                    onTap: onTapTransaction == null
                        ? null
                        : () => onTapTransaction!(transactions[i]),
                    onEdit: () => onEditTransaction(transactions[i]),
                    onDelete: () => onDeleteTransaction(transactions[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _SectionRowHeader extends StatelessWidget {
  const _SectionRowHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
    this.trailingIcon,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: AppTypography.labelLg(color: colors.onSurfaceMuted),
        ),
        TextButton(
          onPressed: onAction,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(actionLabel),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 16),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
