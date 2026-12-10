import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/category_crud_dialogs.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/category_rollup_header_card.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/create_category_dialog.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/holding_summary_tile.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/transaction_detail_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/transactions_history_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/net_worth_summary_card.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transaction_actions.dart';
import 'package:moneymanager_mobile/features/market_sync/presentation/screens/batch_price_update_screen.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class CategoryExplorerScreen extends ConsumerWidget {
  const CategoryExplorerScreen({
    super.key,
    this.categoryId,
  });

  /// When null, displays root categories; otherwise drills into [categoryId].
  final String? categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentId = categoryId;
    if (currentId == null) {
      return _RootExplorerView(
        onOpenCategory: (rollup) => _openSubfolder(context, rollup),
      );
    }

    final colors = context.appColors;
    final rollupAsync = ref.watch(categoryRollupFamily(currentId));
    final childrenAsync = ref.watch(childCategoryRollupsFamily(currentId));
    final holdingsAsync = ref.watch(holdingsInSubtreeFamily(currentId));
    final monthlyTxAsync =
        ref.watch(categoryMonthlyTransactionsFamily(currentId));
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final fxTable = ref.watch(fxRateTableProvider);
    final accounts =
        ref.watch(accountsWithBalancesProvider).valueOrNull ??
            const <AccountWithBalance>[];
    final allCategories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];

    final accountNames = {
      for (final a in accounts) a.account.id: a.account.name,
    };
    final categoryNames = buildCategoryPathLabels(allCategories);

    final currentCategory = rollupAsync.valueOrNull?.category;
    final isInvestment =
        currentCategory?.categoryType == CategoryType.investment;
    final breadcrumbs = _buildBreadcrumbs(currentId, allCategories);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ExplorerStickyHeader(
              title: currentCategory?.name ?? 'Category',
              baseCurrency: baseCurrency,
              onSelectCurrency: (next) =>
                  setBaseCurrencyAndSync(ref, next),
              onOpenSettings: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              ),
              showBack: true,
              showBatchButton: isInvestment,
              onBatchTap: () => _openBatchPrices(context),
              onEditTap: currentCategory == null
                  ? null
                  : () => showEditCategoryDialog(
                        context,
                        ref,
                        category: currentCategory,
                        allCategories: allCategories,
                        baseCurrency: baseCurrency,
                      ),
              onDeleteTap: currentCategory == null
                  ? null
                  : () async {
                      final deleted = await showSafeDeleteCategoryDialog(
                        context,
                        ref,
                        category: currentCategory,
                      );
                      if (deleted && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
              breadcrumbs: breadcrumbs,
              onTapRootBreadcrumb: () =>
                  Navigator.of(context).popUntil((r) => r.isFirst),
              onTapBreadcrumb: (cat) {
                if (cat.id != currentId) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          CategoryExplorerScreen(categoryId: cat.id),
                    ),
                  );
                }
              },
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.xl + AppSpacing.screenBottomInset(context),
                ),
                children: [
                  rollupAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.xl),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (e, _) => LedgerCard(
                      child: Text(
                        'Error: $e',
                        style: AppTypography.bodySm(color: colors.loss),
                      ),
                    ),
                    data: (rollup) => CategoryRollupHeaderCard(rollup: rollup),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  childrenAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (e, _) => Text('Error: $e'),
                    data: (children) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ExplorerSectionHeader(
                          title: 'Subcategories',
                          countLabel: '(${children.length})',
                          onAddTap: () => showCreateCategoryDialog(
                            context,
                            ref,
                            parentCategory: currentCategory,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _CategoryFolderList(
                          rollups: children,
                          emptyText: 'No subcategories inside this folder.',
                          onTap: (r) => _openSubfolder(context, r),
                        ),
                      ],
                    ),
                  ),
                  if (isInvestment ||
                      (holdingsAsync.valueOrNull?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: AppSpacing.section),
                    holdingsAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (e, _) => Text('Error: $e'),
                      data: (holdings) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ExplorerSectionHeader(
                            title: 'Scoped Holdings (Option A)',
                            countLabel:
                                '${holdings.length} ${holdings.length == 1 ? 'asset' : 'assets'}',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          if (holdings.isEmpty)
                            LedgerCard(
                              child: Text(
                                'No active asset holdings in this subtree.',
                                style: AppTypography.bodySm(
                                  color: colors.onSurfaceMuted,
                                ),
                              ),
                            )
                          else
                            LedgerCard(
                              padding: EdgeInsets.zero,
                              child: Column(
                                children: [
                                  for (var i = 0; i < holdings.length; i++) ...[
                                    if (i > 0)
                                      Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: colors.outline,
                                      ),
                                    HoldingSummaryTile(
                                      holding: holdings[i],
                                      baseCurrency: baseCurrency,
                                      fxTable: fxTable,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.section),
                  monthlyTxAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (e, _) => Text('Error: $e'),
                    data: (entries) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ExplorerSectionHeader(
                          title: 'Transactions',
                          countLabel: 'This month',
                          actionLabel: 'History',
                          actionIcon: Icons.arrow_forward,
                          onActionTap: () =>
                              _openCategoryHistory(context, ref, currentId),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _CategoryMonthlyTransactionsCard(
                          entries: entries,
                          baseCurrency: baseCurrency,
                          fxTable: fxTable,
                          accountNames: accountNames,
                          categoryNames: categoryNames,
                          onTap: (tx) => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  TransactionDetailScreen(transaction: tx),
                            ),
                          ),
                          onEdit: (tx) =>
                              showEditTransactionDialog(context, ref, tx),
                          onDelete: (tx) =>
                              confirmDeleteTransaction(context, ref, tx),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Category> _buildBreadcrumbs(
    String targetId,
    List<Category> allCategories,
  ) {
    final byId = {for (final c in allCategories) c.id: c};
    final chain = <Category>[];
    var cursor = byId[targetId];
    while (cursor != null) {
      chain.add(cursor);
      cursor = cursor.parentId == null ? null : byId[cursor.parentId!];
    }
    return chain.reversed.toList(growable: false);
  }

  void _openSubfolder(BuildContext context, CategoryRollup rollup) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryExplorerScreen(categoryId: rollup.category.id),
      ),
    );
  }

  void _openBatchPrices(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const BatchPriceUpdateScreen(),
      ),
    );
  }

  void _openCategoryHistory(
    BuildContext context,
    WidgetRef ref,
    String currentId,
  ) {
    ref.read(historyCategoryFilterProvider.notifier).state = currentId;
    ref.read(historyCategoryFiltersProvider.notifier).state = const {};
    ref.read(historyTypeFilterProvider.notifier).state = HistoryTypeFilter.all;
    ref.read(historyTimeframeProvider.notifier).state = HistoryTimeframe.all;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TransactionsHistoryScreen(),
      ),
    );
  }
}

class _RootExplorerView extends ConsumerWidget {
  const _RootExplorerView({required this.onOpenCategory});

  final ValueChanged<CategoryRollup> onOpenCategory;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(categoryExplorerScopeProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final isPrivate = ref.watch(privacyModeProvider);
    final rootsAsync = ref.watch(rootCategoryRollupsProvider);
    final nowUtc = DateTime.now().toUtc();
    final currentMonthStart = DateTime.utc(nowUtc.year, nowUtc.month, 1);
    final prevMonth = DateTime.utc(nowUtc.year, nowUtc.month - 1, 1);
    final prevShort = DateFormat('MMM').format(prevMonth);
    final dailyPeriod = ref
            .watch(
              dailyCashFlowPeriodFamily(
                (
                  monthStart: currentMonthStart,
                  accountId: null,
                ),
              ),
            )
            .valueOrNull ??
        DailyCashFlowSummary(
          baseCurrency: baseCurrency,
          monthStart: currentMonthStart,
          carriedOverMinor: 0,
          monthlyInflowMinor: 0,
          monthlyOutflowMinor: 0,
          availableDailyCashMinor: 0,
        );

    final isInvestments = scope == CategoryExplorerScope.investments;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _ExplorerStickyHeader(
              title: isInvestments ? 'Investments' : 'Daily Expenses',
              baseCurrency: baseCurrency,
              onSelectCurrency: (next) =>
                  setBaseCurrencyAndSync(ref, next),
              onOpenSettings: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              ),
              showBack: false,
              showBatchButton: isInvestments,
              onBatchTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BatchPriceUpdateScreen(),
                ),
              ),
              scopeControl: LedgerSegmentedControl<CategoryExplorerScope>(
                options: const [
                  LedgerSegmentOption(
                    value: CategoryExplorerScope.expenses,
                    label: 'Daily Expenses',
                  ),
                  LedgerSegmentOption(
                    value: CategoryExplorerScope.investments,
                    label: 'Investments',
                  ),
                ],
                selected: scope,
                onChanged: (next) => ref
                    .read(categoryExplorerScopeProvider.notifier)
                    .state = next,
              ),
              breadcrumbs: const [],
              onTapRootBreadcrumb: () {},
              onTapBreadcrumb: (_) {},
            ),
            Expanded(
              child: rootsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('Error: $e')),
                data: (roots) {
                  final filtered = isInvestments
                      ? roots
                          .where(
                            (r) =>
                                r.category.categoryType ==
                                CategoryType.investment,
                          )
                          .toList(growable: false)
                      : roots
                          .where(
                            (r) =>
                                r.category.categoryType !=
                                CategoryType.investment,
                          )
                          .toList(growable: false);

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.lg,
                      AppSpacing.pageMargin,
                      AppSpacing.xl,
                    ),
                    children: [
                      if (!isInvestments)
                        DailyCashHeroCard(
                          baseCurrency: baseCurrency,
                          availableDailyCashMinor:
                              dailyPeriod.availableDailyCashMinor,
                          carriedOverMinor: dailyPeriod.carriedOverMinor,
                          prevMonthShortName: prevShort,
                          monthlyInflowMinor: dailyPeriod.monthlyInflowMinor,
                          monthlyOutflowMinor: dailyPeriod.monthlyOutflowMinor,
                          isPrivate: isPrivate,
                          onTogglePrivacy: () => ref
                              .read(privacyModeProvider.notifier)
                              .state = !isPrivate,
                        )
                      else
                        _RootInvestmentSummaryCard(
                          baseCurrency: baseCurrency,
                          rollups: filtered,
                        ),
                      const SizedBox(height: AppSpacing.section),
                      _ExplorerSectionHeader(
                        title: isInvestments
                            ? 'Investment Folders'
                            : 'Expense Categories',
                        countLabel: '(${filtered.length})',
                        onAddTap: () => showCreateCategoryDialog(
                          context,
                          ref,
                          defaultType: isInvestments
                              ? CategoryType.investment
                              : CategoryType.expense,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _CategoryFolderList(
                        rollups: filtered,
                        emptyText: isInvestments
                            ? 'No investment categories yet. Tap + to create one.'
                            : 'No expense or reserve categories yet. Tap + to create one.',
                        onTap: onOpenCategory,
                      ),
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
}

class _RootInvestmentSummaryCard extends StatelessWidget {
  const _RootInvestmentSummaryCard({
    required this.baseCurrency,
    required this.rollups,
  });

  final String baseCurrency;
  final List<CategoryRollup> rollups;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    var buyingPower = 0;
    var costBasis = 0;
    var marketValue = 0;
    var realizedPl = 0;
    for (final r in rollups) {
      buyingPower += r.uninvestedCashMinor;
      costBasis += r.totalInvestedMinor;
      marketValue += r.currentPortfolioValueMinor;
      realizedPl += r.realizedPlMinor;
    }
    final unrealizedPl = marketValue - costBasis;
    final plPct = DecimalMath.computeReturnPercent(
      profitLossMinor: unrealizedPl,
      costBasisMinor: costBasis,
    );
    final totalValue = buyingPower + marketValue;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOTAL PORTFOLIO VALUE',
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
              if (costBasis > 0)
                LedgerBadge(
                  label:
                      '${MoneyFormatter.formatDecimal(plPct, maxFractionDigits: 1, showPlusSign: true)}%',
                  variant: unrealizedPl >= 0
                      ? LedgerBadgeVariant.gain
                      : LedgerBadgeVariant.loss,
                  tabular: true,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          MoneyText(
            MoneyFormatter.formatMinorUnits(totalValue, baseCurrency),
            style: AppTypography.displayLgMobile(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _PairStat(
                        label: 'Buying Power',
                        value: MoneyFormatter.formatMinorUnits(
                          buyingPower,
                          baseCurrency,
                        ),
                        valueColor: colors.onSurface,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _PairStat(
                        label: 'Cost Basis',
                        value: MoneyFormatter.formatMinorUnits(
                          costBasis,
                          baseCurrency,
                        ),
                        valueColor: colors.onSurface,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: _PairStat(
                        label: 'Unrealized P/L',
                        value: MoneyFormatter.formatMinorUnits(
                          unrealizedPl,
                          baseCurrency,
                          showPlusSign: true,
                        ),
                        valueColor:
                            unrealizedPl >= 0 ? colors.gain : colors.loss,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: _PairStat(
                        label: 'Realized P/L',
                        value: MoneyFormatter.formatMinorUnits(
                          realizedPl,
                          baseCurrency,
                          showPlusSign: true,
                        ),
                        valueColor:
                            realizedPl >= 0 ? colors.gain : colors.loss,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PairStat extends StatelessWidget {
  const _PairStat({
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
          style: AppTypography.bodySm(color: valueColor, tabular: true),
        ),
      ],
    );
  }
}

class _ExplorerStickyHeader extends StatelessWidget {
  const _ExplorerStickyHeader({
    required this.title,
    required this.baseCurrency,
    required this.onSelectCurrency,
    required this.onOpenSettings,
    required this.showBack,
    required this.showBatchButton,
    required this.onBatchTap,
    this.onEditTap,
    this.onDeleteTap,
    required this.breadcrumbs,
    required this.onTapRootBreadcrumb,
    required this.onTapBreadcrumb,
    this.scopeControl,
  });

  static const _supportedCurrencies = ['IDR', 'USD', 'SGD', 'EUR'];

  final String title;
  final String baseCurrency;
  final ValueChanged<String> onSelectCurrency;
  final VoidCallback onOpenSettings;
  final bool showBack;
  final bool showBatchButton;
  final VoidCallback onBatchTap;
  final VoidCallback? onEditTap;
  final VoidCallback? onDeleteTap;
  final Widget? scopeControl;
  final List<Category> breadcrumbs;
  final VoidCallback onTapRootBreadcrumb;
  final ValueChanged<Category> onTapBreadcrumb;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outline, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (showBack) ...[
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(AppRadius.regular),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.arrow_back,
                      size: 20,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.headlineMd(color: colors.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Switch base currency',
                initialValue: baseCurrency,
                onSelected: onSelectCurrency,
                itemBuilder: (_) => _supportedCurrencies
                    .map(
                      (c) => PopupMenuItem<String>(value: c, child: Text(c)),
                    )
                    .toList(growable: false),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceElevated,
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    border: Border.all(color: colors.outline, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        baseCurrency,
                        style: AppTypography.labelSm(
                          color: colors.onSurface,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.expand_more,
                        size: 14,
                        color: colors.onSurfaceMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (showBatchButton) ...[
                const SizedBox(width: AppSpacing.xs),
                InkWell(
                  onTap: onBatchTap,
                  borderRadius: BorderRadius.circular(AppRadius.regular),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 36),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadius.regular),
                      border: Border.all(color: colors.outline, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_note,
                          size: 16,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Batch Update',
                          style: AppTypography.labelSm(color: colors.onSurface),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              Tooltip(
                message: 'Settings',
                child: InkWell(
                  onTap: onOpenSettings,
                  borderRadius: BorderRadius.circular(AppRadius.regular),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.surfaceElevated,
                      borderRadius: BorderRadius.circular(AppRadius.regular),
                      border: Border.all(color: colors.outline, width: 1),
                    ),
                    child: Icon(
                      Icons.settings_outlined,
                      size: 18,
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (scopeControl != null) ...[
            const SizedBox(height: AppSpacing.sm),
            scopeControl!,
          ],
          if (breadcrumbs.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        InkWell(
                          onTap: onTapRootBreadcrumb,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(
                              'All Categories',
                              style: AppTypography.labelSm(
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                          ),
                        ),
                        for (var i = 0; i < breadcrumbs.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                            ),
                            child: Text(
                              '/',
                              style: AppTypography.labelSm(
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => onTapBreadcrumb(breadcrumbs[i]),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                breadcrumbs[i].name,
                                style: AppTypography.labelSm(
                                  color: i == breadcrumbs.length - 1
                                      ? colors.primary
                                      : colors.onSurfaceMuted,
                                ).copyWith(
                                  fontWeight: i == breadcrumbs.length - 1
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                if (onEditTap != null || onDeleteTap != null)
                  PopupMenuButton<String>(
                    tooltip: 'Category options',
                    onSelected: (action) {
                      if (action == 'edit') onEditTap?.call();
                      if (action == 'delete') onDeleteTap?.call();
                    },
                    itemBuilder: (_) => [
                      if (onEditTap != null)
                        const PopupMenuItem(
                          value: 'edit',
                          child: Text('Edit Category'),
                        ),
                      if (onDeleteTap != null)
                        const PopupMenuItem(
                          value: 'delete',
                          child: Text('Delete Category'),
                        ),
                    ],
                    child: SizedBox(
                      width: 32,
                      height: 32,
                      child: Icon(
                        Icons.more_vert,
                        size: 18,
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ExplorerSectionHeader extends StatelessWidget {
  const _ExplorerSectionHeader({
    required this.title,
    required this.countLabel,
    this.onAddTap,
    this.actionLabel,
    this.actionIcon,
    this.onActionTap,
  });

  final String title;
  final String countLabel;
  final VoidCallback? onAddTap;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: AppTypography.labelLg(color: colors.onSurfaceMuted),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              countLabel,
              style: AppTypography.labelSm(
                color: colors.onSurfaceMuted,
                tabular: true,
              ),
            ),
          ],
        ),
        if (onAddTap != null)
          InkWell(
            onTap: onAddTap,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: colors.outline, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.create_new_folder_outlined,
                    size: 14,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Add Category',
                    style: AppTypography.labelSm(color: colors.primary),
                  ),
                ],
              ),
            ),
          )
        else if (onActionTap != null && actionLabel != null)
          TextButton(
            onPressed: onActionTap,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(actionLabel!),
                if (actionIcon != null) ...[
                  const SizedBox(width: 4),
                  Icon(actionIcon, size: 16),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _CategoryFolderList extends StatelessWidget {
  const _CategoryFolderList({
    required this.rollups,
    required this.emptyText,
    required this.onTap,
  });

  final List<CategoryRollup> rollups;
  final String emptyText;
  final ValueChanged<CategoryRollup> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (rollups.isEmpty) {
      return LedgerCard(
        child: Text(
          emptyText,
          style: AppTypography.bodySm(color: colors.onSurfaceMuted),
        ),
      );
    }

    return LedgerCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rollups.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.outline),
            _CategoryFolderRow(
              rollup: rollups[i],
              onTap: () => onTap(rollups[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryFolderRow extends StatelessWidget {
  const _CategoryFolderRow({
    required this.rollup,
    required this.onTap,
  });

  final CategoryRollup rollup;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isExpense = rollup.category.categoryType == CategoryType.expense;
    final isInvestment = rollup.category.categoryType == CategoryType.investment;
    final cap = rollup.effectiveMonthlyBudgetCapMinor;
    final ratio = (cap != null && cap > 0)
        ? (rollup.spentThisMonthMinor / cap).clamp(0.0, 1.0)
        : 0.0;
    final isOver = cap != null && rollup.spentThisMonthMinor > cap;
    final isGain = rollup.unrealizedPlMinor >= 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.folder_outlined, size: 20, color: colors.primary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    rollup.category.name,
                    style: AppTypography.bodyMd(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                if (isExpense && cap != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      MoneyText(
                        '${MoneyFormatter.formatMinorUnits(rollup.spentThisMonthMinor, rollup.baseCurrency, showSymbol: false)} / '
                        '${MoneyFormatter.formatMinorUnits(cap, rollup.baseCurrency, showSymbol: false)}',
                        style: AppTypography.bodyMd(
                          color: isOver ? colors.loss : colors.onSurface,
                          fontWeight: FontWeight.w500,
                          tabular: true,
                        ),
                      ),
                      if (rollup.category.monthlyBudgetCapMinor != null &&
                          rollup.category.budgetCapCurrency.toUpperCase() !=
                              rollup.baseCurrency.toUpperCase())
                        MoneyText(
                          'Cap: ${MoneyFormatter.formatMinorUnits(rollup.category.monthlyBudgetCapMinor!, rollup.category.budgetCapCurrency)}',
                          style: AppTypography.labelSm(
                            color: colors.onSurfaceMuted,
                            tabular: true,
                          ),
                        ),
                    ],
                  )
                else
                  MoneyText(
                    MoneyFormatter.formatMinorUnits(
                      isExpense
                          ? rollup.spentThisMonthMinor
                          : rollup.totalValueMinor,
                      rollup.baseCurrency,
                    ),
                    style: AppTypography.bodyMd(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                      tabular: true,
                    ),
                  ),
              ],
            ),
            if (isExpense && cap != null) ...[
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.full),
                child: Container(
                  height: 6,
                  color: colors.surfaceSunken,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: ratio,
                    child: Container(
                      color: isOver ? colors.loss : colors.primary,
                    ),
                  ),
                ),
              ),
            ] else if (isInvestment && rollup.totalInvestedMinor > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  LedgerBadge(
                    label:
                        '${MoneyFormatter.formatDecimal(rollup.unrealizedPlPercent, maxFractionDigits: 1, showPlusSign: true)}%',
                    variant: isGain
                        ? LedgerBadgeVariant.gain
                        : LedgerBadgeVariant.loss,
                    tabular: true,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CategoryMonthlyTransactionsCard extends StatelessWidget {
  const _CategoryMonthlyTransactionsCard({
    required this.entries,
    required this.baseCurrency,
    required this.fxTable,
    required this.accountNames,
    required this.categoryNames,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final List<LedgerTransaction> entries;
  final String baseCurrency;
  final FxRateTable fxTable;
  final Map<String, String> accountNames;
  final Map<String, String> categoryNames;
  final ValueChanged<LedgerTransaction> onTap;
  final ValueChanged<LedgerTransaction> onEdit;
  final ValueChanged<LedgerTransaction> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (entries.isEmpty) {
      return LedgerCard(
        child: Text(
          'No records in this folder or its subcategories this month.',
          style: AppTypography.bodySm(color: colors.onSurfaceMuted),
        ),
      );
    }

    return LedgerCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < entries.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, color: colors.outline),
            LedgerTransactionTile(
              transaction: entries[i],
              baseCurrency: baseCurrency,
              fxTable: fxTable,
              accountNames: accountNames,
              categoryNames: categoryNames,
              showDate: true,
              onTap: () => onTap(entries[i]),
              onEdit: () => onEdit(entries[i]),
              onDelete: () => onDelete(entries[i]),
            ),
          ],
        ],
      ),
    );
  }
}
