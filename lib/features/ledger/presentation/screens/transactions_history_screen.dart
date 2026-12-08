import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transaction_actions.dart';

class TransactionsHistoryScreen extends ConsumerWidget {
  const TransactionsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final timeframe = ref.watch(historyTimeframeProvider);
    final typeFilter = ref.watch(historyTypeFilterProvider);
    final txAsync = ref.watch(filteredHistoryTransactionsProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final fxTable = ref.watch(fxRateTableProvider);
    final accounts =
        ref.watch(accountsWithBalancesProvider).valueOrNull ??
            const <AccountWithBalance>[];
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];

    final accountNames = {
      for (final a in accounts) a.account.id: a.account.name,
    };
    final categoryNames = {for (final c in categories) c.id: c.name};

    final transactions = txAsync.valueOrNull ?? const <LedgerTransaction>[];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  bottom: BorderSide(color: colors.outline, width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (Navigator.of(context).canPop()) ...[
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius:
                              BorderRadius.circular(AppRadius.regular),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: colors.surfaceElevated,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.regular),
                              border:
                                  Border.all(color: colors.outline, width: 1),
                            ),
                            child: Icon(
                              Icons.arrow_back,
                              size: 18,
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Money Movement',
                              style: AppTypography.labelSm(
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                            Text(
                              'Record History',
                              style: AppTypography.headlineMd(
                                color: colors.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                      LedgerBadge(
                        label:
                            '${transactions.length} ${transactions.length == 1 ? 'record' : 'records'}',
                        variant: LedgerBadgeVariant.neutral,
                        tabular: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerSegmentedControl<HistoryTimeframe>(
                    options: const [
                      LedgerSegmentOption(
                        value: HistoryTimeframe.daily,
                        label: 'Daily',
                      ),
                      LedgerSegmentOption(
                        value: HistoryTimeframe.weekly,
                        label: 'Weekly',
                      ),
                      LedgerSegmentOption(
                        value: HistoryTimeframe.monthly,
                        label: 'Monthly',
                      ),
                      LedgerSegmentOption(
                        value: HistoryTimeframe.yearly,
                        label: 'Yearly',
                      ),
                      LedgerSegmentOption(
                        value: HistoryTimeframe.all,
                        label: 'All',
                      ),
                    ],
                    selected: timeframe,
                    onChanged: (next) =>
                        ref.read(historyTimeframeProvider.notifier).state = next,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final opt in _typeOptions) ...[
                          if (opt != _typeOptions.first)
                            const SizedBox(width: AppSpacing.xs),
                          LedgerFilterPill(
                            label: opt.$2,
                            selected: typeFilter == opt.$1,
                            onTap: () => ref
                                .read(historyTypeFilterProvider.notifier)
                                .state = opt.$1,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: txAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text('Error loading activity: $err'),
                ),
                data: (items) {
                  final summary = _computePeriodTotals(
                    items,
                    baseCurrency,
                    fxTable,
                  );
                  final groups = _groupTransactions(items);

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.lg,
                      AppSpacing.pageMargin,
                      AppSpacing.xl,
                    ),
                    children: [
                      _PeriodSummaryCard(
                        periodLabel: _periodLabel(timeframe),
                        baseCurrency: baseCurrency,
                        inflowMinor: summary.inflowMinor,
                        outflowMinor: summary.outflowMinor,
                      ),
                      const SizedBox(height: AppSpacing.section),
                      if (groups.isEmpty)
                        LedgerCard(
                          child: Text(
                            'No matching records for this filter.',
                            style: AppTypography.bodySm(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        )
                      else
                        for (final group in groups) ...[
                          _HistoryGroupCard(
                            title: group.label,
                            transactions: group.items,
                            baseCurrency: baseCurrency,
                            fxTable: fxTable,
                            accountNames: accountNames,
                            categoryNames: categoryNames,
                            onEdit: (tx) =>
                                showEditTransactionDialog(context, ref, tx),
                            onDelete: (tx) =>
                                confirmDeleteTransaction(context, ref, tx),
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _typeOptions = [
    (HistoryTypeFilter.all, 'All Types'),
    (HistoryTypeFilter.income, 'Income'),
    (HistoryTypeFilter.expense, 'Expense'),
    (HistoryTypeFilter.transfer, 'Transfer'),
    (HistoryTypeFilter.trade, 'Trade'),
  ];

  ({int inflowMinor, int outflowMinor}) _computePeriodTotals(
    List<LedgerTransaction> items,
    String baseCurrency,
    FxRateTable fxTable,
  ) {
    final target = baseCurrency.toUpperCase();
    var inflow = 0;
    var outflow = 0;
    for (final tx in items) {
      if (tx.txType == TransactionType.accountTransfer ||
          tx.txType == TransactionType.categoryReallocation ||
          tx.txType == TransactionType.balanceAdjustment) {
        continue;
      }
      final sameStoredBase = tx.baseCurrency.toUpperCase() == target;
      for (final e in tx.entries) {
        final rawAbs = e.amountMinor.abs();
        final convertedAbs = e.currency.toUpperCase() == target
            ? rawAbs
            : (sameStoredBase && e.fxRateToBase > Decimal.zero
                ? DecimalMath.convertMinorUnits(
                    amountMinor: rawAbs,
                    fromCurrency: e.currency,
                    toCurrency: baseCurrency,
                    fxRate: e.fxRateToBase,
                  )
                : fxTable
                    .convertMinor(
                      amountMinor: rawAbs,
                      fromCurrency: e.currency,
                      toCurrency: baseCurrency,
                    )
                    .amountMinor);
        if (e.entryRole == LedgerEntryRole.inflow ||
            e.entryRole == LedgerEntryRole.dividendYield) {
          inflow += convertedAbs;
        } else if (e.entryRole == LedgerEntryRole.outflow ||
            e.entryRole == LedgerEntryRole.dividendFee) {
          outflow += convertedAbs;
        }
      }
    }
    return (inflowMinor: inflow, outflowMinor: outflow);
  }

  List<({String label, List<LedgerTransaction> items})> _groupTransactions(
    List<LedgerTransaction> items,
  ) {
    if (items.isEmpty) return const [];
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(Duration(days: now.weekday - 1));

    final todayItems = <LedgerTransaction>[];
    final weekItems = <LedgerTransaction>[];
    final earlierItems = <LedgerTransaction>[];

    for (final tx in items) {
      final local = tx.occurredAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      if (!day.isBefore(todayStart)) {
        todayItems.add(tx);
      } else if (!day.isBefore(weekStart)) {
        weekItems.add(tx);
      } else {
        earlierItems.add(tx);
      }
    }

    return [
      if (todayItems.isNotEmpty)
        (
          label: 'TODAY · ${DateFormat('MMM d').format(todayStart).toUpperCase()}',
          items: todayItems,
        ),
      if (weekItems.isNotEmpty)
        (
          label: 'THIS WEEK',
          items: weekItems,
        ),
      if (earlierItems.isNotEmpty)
        (
          label: 'EARLIER',
          items: earlierItems,
        ),
    ];
  }

  String _periodLabel(HistoryTimeframe tf) {
    final now = DateTime.now();
    return switch (tf) {
      HistoryTimeframe.daily => 'TODAY · ${DateFormat('MMM d, y').format(now).toUpperCase()}',
      HistoryTimeframe.weekly => 'THIS WEEK',
      HistoryTimeframe.monthly => DateFormat('MMMM y').format(now).toUpperCase(),
      HistoryTimeframe.yearly => 'FULL YEAR ${now.year}',
      HistoryTimeframe.all => 'ALL TIME',
    };
  }
}

class _PeriodSummaryCard extends StatelessWidget {
  const _PeriodSummaryCard({
    required this.periodLabel,
    required this.baseCurrency,
    required this.inflowMinor,
    required this.outflowMinor,
  });

  final String periodLabel;
  final String baseCurrency;
  final int inflowMinor;
  final int outflowMinor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final netMinor = inflowMinor - outflowMinor;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                periodLabel,
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
              Text(
                'Net Movement',
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
            ],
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
                    child: _SummaryCell(
                      label: 'Inflow',
                      value: MoneyFormatter.formatMinorUnits(
                        inflowMinor,
                        baseCurrency,
                        showSymbol: false,
                        showPlusSign: true,
                      ),
                      color: colors.gain,
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: _SummaryCell(
                        label: 'Outflow',
                        value: MoneyFormatter.formatMinorUnits(
                          -outflowMinor,
                          baseCurrency,
                          showSymbol: false,
                        ),
                        color: colors.loss,
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: colors.outline),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: _SummaryCell(
                        label: 'Net',
                        value: MoneyFormatter.formatMinorUnits(
                          netMinor,
                          baseCurrency,
                          showSymbol: false,
                          showPlusSign: true,
                        ),
                        color: colors.onSurface,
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

class _SummaryCell extends StatelessWidget {
  const _SummaryCell({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.labelSm(color: colors.onSurfaceMuted)),
        const SizedBox(height: 2),
        MoneyText(
          value,
          style: AppTypography.bodySm(color: color, tabular: true),
        ),
      ],
    );
  }
}

class _HistoryGroupCard extends StatelessWidget {
  const _HistoryGroupCard({
    required this.title,
    required this.transactions,
    required this.baseCurrency,
    required this.fxTable,
    required this.accountNames,
    required this.categoryNames,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final List<LedgerTransaction> transactions;
  final String baseCurrency;
  final FxRateTable fxTable;
  final Map<String, String> accountNames;
  final Map<String, String> categoryNames;
  final ValueChanged<LedgerTransaction> onEdit;
  final ValueChanged<LedgerTransaction> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return LedgerCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceSunken,
              border: Border(
                bottom: BorderSide(color: colors.outline, width: 1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                Text(
                  '${transactions.length} ${transactions.length == 1 ? 'entry' : 'entries'}',
                  style: AppTypography.labelSm(
                    color: colors.onSurfaceMuted,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          for (var i = 0; i < transactions.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.outline),
            LedgerTransactionTile(
              transaction: transactions[i],
              baseCurrency: baseCurrency,
              fxTable: fxTable,
              accountNames: accountNames,
              categoryNames: categoryNames,
              showDate: true,
              onEdit: () => onEdit(transactions[i]),
              onDelete: () => onDelete(transactions[i]),
            ),
          ],
        ],
      ),
    );
  }
}
