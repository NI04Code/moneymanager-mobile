import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/theme/account_icons.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/converted_money_text.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/net_worth_summary_card.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/root_category_breakdown_list.dart';

class InvestmentOverviewBody extends StatelessWidget {
  const InvestmentOverviewBody({
    super.key,
    required this.baseCurrency,
    this.fxTable,
    required this.isPrivate,
    required this.onTogglePrivacy,
    required this.buyingPowerBaseMinor,
    required this.brokerageAccounts,
    required this.investmentRollups,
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
  final bool isPrivate;
  final VoidCallback onTogglePrivacy;
  final int buyingPowerBaseMinor;
  final List<AccountWithBalance> brokerageAccounts;
  final List<CategoryRollup> investmentRollups;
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
    final invBuckets = investmentRollups
        .where((r) => r.category.categoryType == CategoryType.investment)
        .toList(growable: false);

    final totalInvested = invBuckets.fold<int>(
      0,
      (acc, r) => acc + r.totalInvestedMinor,
    );
    final totalMarket = invBuckets.fold<int>(
      0,
      (acc, r) => acc + r.currentPortfolioValueMinor,
    );
    final totalUnrealized = invBuckets.fold<int>(
      0,
      (acc, r) => acc + r.unrealizedPlMinor,
    );
    final hasMissingFx = invBuckets.any((r) => r.hasMissingFxRate);
    final plPct = totalInvested == 0
        ? Decimal.zero
        : DecimalMath.computeReturnPercent(
            profitLossMinor: totalUnrealized,
            costBasisMinor: totalInvested,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InvestmentPortfolioHeroCard(
          baseCurrency: baseCurrency,
          buyingPowerMinor: buyingPowerBaseMinor,
          marketValueMinor: totalMarket,
          investedCostBasisMinor: totalInvested,
          totalPlMinor: totalUnrealized,
          plPercent: plPct,
          hasMissingFxRate: hasMissingFx,
          isPrivate: isPrivate,
          onTogglePrivacy: onTogglePrivacy,
        ),
        const SizedBox(height: AppSpacing.section),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Brokerage Accounts',
              style: AppTypography.labelLg(color: colors.onSurfaceMuted),
            ),
            TextButton(
              onPressed: onManageAccounts,
              child: const Text('Manage'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (brokerageAccounts.isEmpty)
          LedgerCard(
            child: Text(
              'No brokerage accounts yet. Add an Investment account in Accounts.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          )
        else
          SizedBox(
            height: brokerageAccounts.any(
              (a) =>
                  a.account.currency.toUpperCase() !=
                  baseCurrency.toUpperCase(),
            )
                ? 112
                : 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: brokerageAccounts.length,
              separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (_, idx) => SizedBox(
                width: 184,
                child: _BrokerageCard(
                  item: brokerageAccounts[idx],
                  baseCurrency: baseCurrency,
                  fxTable: fxTable,
                  colors: colors,
                  onTap: onManageAccounts,
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.section),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Portfolio Buckets',
              style: AppTypography.labelLg(color: colors.onSurfaceMuted),
            ),
            TextButton(
              onPressed: onExploreCategories,
              child: const Text('Explore tree'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        RootCategoryBreakdownList(
          rollups: invBuckets,
          onSelectCategory: onSelectCategory,
          emptyMessage: 'No investment buckets yet.',
        ),
        const SizedBox(height: AppSpacing.section),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Trades & Yields',
              style: AppTypography.labelLg(color: colors.onSurfaceMuted),
            ),
            TextButton.icon(
              onPressed: onOpenHistory,
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('Record History'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (transactions.isEmpty)
          LedgerCard(
            child: Text(
              'No investment trades or yields recorded yet.',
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

class _BrokerageCard extends StatelessWidget {
  const _BrokerageCard({
    required this.item,
    required this.baseCurrency,
    required this.fxTable,
    required this.colors,
    required this.onTap,
  });

  final AccountWithBalance item;
  final String baseCurrency;
  final FxRateTable? fxTable;
  final AppColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cashResolved = resolveConvertedMoney(
      amountMinor: item.cashBalanceMinor,
      nativeCurrency: item.account.currency,
      baseCurrency: baseCurrency,
      fxTable: fxTable,
      prefix: 'Cash: ',
    );

    return LedgerCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Icon(
                resolveAccountSubtypeIcon(item.account.subtype.dbValue),
                size: 16,
                color: colors.onSurfaceMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  item.account.name,
                  style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          ConvertedMoneyText(
            amountMinor: item.totalValueMinor,
            nativeCurrency: item.account.currency,
            baseCurrency: baseCurrency,
            fxTable: fxTable,
            shrinkToFit: true,
            crossAxisAlignment: CrossAxisAlignment.start,
            primaryStyle: AppTypography.titleMd(
              color: colors.onSurface,
              tabular: true,
            ),
          ),
          const SizedBox(height: 2),
          MoneyText(
            cashResolved.primary,
            shrinkToFit: true,
            style: AppTypography.labelSm(
              color: colors.onSurfaceMuted,
              tabular: true,
            ),
          ),
        ],
      ),
    );
  }
}
