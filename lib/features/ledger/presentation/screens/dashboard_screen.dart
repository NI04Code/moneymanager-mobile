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
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/categories/presentation/screens/category_explorer_screen.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/transaction_detail_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/transactions_history_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/daily_overview_body.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/investment_overview_body.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transaction_actions.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/screens/recurring_workflows_screen.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/widgets/clock_tamper_banner.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/widgets/pending_due_confirmation_sheet.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  static const _supportedCurrencies = ['IDR', 'USD', 'SGD', 'EUR'];

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  int _monthDirection = 1;
  double _dragOffsetX = 0;
  bool _isDragging = false;

  void _stepMonth({
    required DateTime current,
    required int deltaMonths,
    required bool canGoNextMonth,
  }) {
    if (deltaMonths > 0 && !canGoNextMonth) return;
    setState(() {
      _monthDirection = deltaMonths >= 0 ? 1 : -1;
      _dragOffsetX = 0;
      _isDragging = false;
    });
    ref.read(selectedDailyMonthProvider.notifier).state = DateTime.utc(
      current.year,
      current.month + deltaMonths,
      1,
    );
  }

  void _onDailyDragUpdate(DragUpdateDetails details, bool canGoNextMonth) {
    final delta = details.primaryDelta ?? 0;
    final next = _dragOffsetX + delta;
    // Apply subtle resistance when trying to swipe left past max allowed month.
    final clamped = (!canGoNextMonth && next < 0)
        ? (next * 0.2).clamp(-16.0, 0.0)
        : next.clamp(-48.0, 48.0);
    setState(() {
      _isDragging = true;
      _dragOffsetX = clamped;
    });
  }

  void _onDailyDragEnd(
    DragEndDetails details,
    DateTime selectedMonth,
    bool canGoNextMonth,
  ) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity > 240 || _dragOffsetX > 36) {
      _stepMonth(
        current: selectedMonth,
        deltaMonths: -1,
        canGoNextMonth: canGoNextMonth,
      );
      return;
    }
    if ((velocity < -240 || _dragOffsetX < -36) && canGoNextMonth) {
      _stepMonth(
        current: selectedMonth,
        deltaMonths: 1,
        canGoNextMonth: canGoNextMonth,
      );
      return;
    }
    setState(() {
      _isDragging = false;
      _dragOffsetX = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final isPrivate = ref.watch(privacyModeProvider);
    final scope = ref.watch(dashboardScopeProvider);
    final selectedMonth = ref.watch(selectedDailyMonthProvider);
    final selectedAccountId = ref.watch(dashboardAccountFilterProvider);
    final accountsAsync = ref.watch(accountsWithBalancesProvider);
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];
    final rootsAsync = ref.watch(overviewCategoryRollupsProvider);
    final dailyPeriodAsync = ref.watch(overviewDailyPeriodProvider);
    final recentTxAsync = ref.watch(filteredOverviewTransactionsProvider);
    final fxTable = ref.watch(fxRateTableProvider);

    final allAccounts = accountsAsync.valueOrNull ?? const <AccountWithBalance>[];
    final workspaceType = scope == DashboardScope.expenses
        ? AccountType.daily
        : AccountType.investment;
    final workspaceAccounts = allAccounts
        .where((item) => item.account.accountType == workspaceType)
        .toList(growable: false);
    final accountNames = {
      for (final item in allAccounts) item.account.id: item.account.name,
    };
    final categoryNames = buildCategoryPathLabels(categories);
    final dueWorkflows = ref.watch(pendingDueWorkflowsProvider);

    final nowUtc = DateTime.now().toUtc();
    final maxAllowedMonth = DateTime.utc(nowUtc.year, nowUtc.month + 1, 1);
    final canGoNextMonth = selectedMonth.isBefore(maxAllowedMonth);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _OverviewStickyHeader(
              baseCurrency: baseCurrency,
              scope: scope,
              selectedMonth: selectedMonth,
              canGoNextMonth: canGoNextMonth,
              dueCount: dueWorkflows.length,
              onSelectCurrency: (currency) =>
                  setBaseCurrencyAndSync(ref, currency),
              onOpenRecurring: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RecurringWorkflowsScreen(),
                ),
              ),
              onOpenSettings: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              ),
              onScopeChanged: (next) {
                ref.read(dashboardScopeProvider.notifier).state = next;
                ref.read(dashboardAccountFilterProvider.notifier).state = null;
              },
              onPrevMonth: () => _stepMonth(
                current: selectedMonth,
                deltaMonths: -1,
                canGoNextMonth: canGoNextMonth,
              ),
              onNextMonth: () => _stepMonth(
                current: selectedMonth,
                deltaMonths: 1,
                canGoNextMonth: canGoNextMonth,
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragUpdate: scope == DashboardScope.expenses
                    ? (d) => _onDailyDragUpdate(d, canGoNextMonth)
                    : null,
                onHorizontalDragEnd: scope == DashboardScope.expenses
                    ? (d) => _onDailyDragEnd(d, selectedMonth, canGoNextMonth)
                    : null,
                onHorizontalDragCancel: scope == DashboardScope.expenses
                    ? () => setState(() {
                          _isDragging = false;
                          _dragOffsetX = 0;
                        })
                    : null,
                child: RefreshIndicator(
                  onRefresh: () => ref
                      .read(priceSyncServiceProvider)
                      .syncIfStale(force: true),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.lg,
                      AppSpacing.pageMargin,
                      AppSpacing.xl,
                    ),
                    children: [
                      const TrustedClockBannerConsumer(),
                      if (dueWorkflows.isNotEmpty) ...[
                        LedgerCard(
                          onTap: () => PendingDueConfirmationSheet.show(
                            context,
                            dueWorkflows: dueWorkflows,
                          ),
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Row(
                            children: [
                              LedgerBadge(
                                label: '${dueWorkflows.length} Due',
                                variant: LedgerBadgeVariant.warning,
                                tabular: true,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      dueWorkflows.length == 1
                                          ? dueWorkflows.first.title
                                          : '${dueWorkflows.length} recurring workflows due',
                                      style: AppTypography.bodyMd(
                                        color: colors.onSurface,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      'Tap to review and post steps',
                                      style: AppTypography.bodySm(
                                        color: colors.onSurfaceMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                'Review',
                                style: AppTypography.labelLg(
                                  color: colors.primary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.chevron_right,
                                size: 16,
                                color: colors.primary,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (workspaceAccounts.isNotEmpty) ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              LedgerFilterPill(
                                label: 'All Accounts',
                                selected: selectedAccountId == null,
                                onTap: () => ref
                                    .read(dashboardAccountFilterProvider.notifier)
                                    .state = null,
                              ),
                              for (final item in workspaceAccounts) ...[
                                const SizedBox(width: AppSpacing.xs),
                                LedgerFilterPill(
                                  label: item.account.name,
                                  selected:
                                      selectedAccountId == item.account.id,
                                  onTap: () => ref
                                      .read(
                                        dashboardAccountFilterProvider.notifier,
                                      )
                                      .state = item.account.id,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      rootsAsync.when(
                        loading: () => const Center(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.xl),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                        error: (err, _) => LedgerCard(
                          child: Text(
                            'Error loading overview: $err',
                            style: AppTypography.bodySm(color: colors.loss),
                          ),
                        ),
                        data: (rollups) {
                          if (scope == DashboardScope.expenses) {
                            final period = dailyPeriodAsync.valueOrNull ??
                                DailyCashFlowSummary(
                                  baseCurrency: baseCurrency,
                                  monthStart: selectedMonth,
                                  carriedOverMinor: 0,
                                  monthlyInflowMinor: 0,
                                  monthlyOutflowMinor: 0,
                                  availableDailyCashMinor: 0,
                                );
                            final monthKey = ValueKey(
                              '${selectedMonth.year}-${selectedMonth.month}',
                            );
                            return ClipRect(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(end: _dragOffsetX),
                                duration: _isDragging
                                    ? Duration.zero
                                    : const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                builder: (context, dx, child) {
                                  return Transform.translate(
                                    offset: Offset(dx, 0),
                                    child: child,
                                  );
                                },
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 260),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  layoutBuilder: (currentChild, previousChildren) {
                                    return Stack(
                                      alignment: Alignment.topCenter,
                                      children: [
                                        ...previousChildren,
                                        if (currentChild != null) currentChild,
                                      ],
                                    );
                                  },
                                  transitionBuilder: (child, animation) {
                                    final isIncoming = child.key == monthKey;
                                    final beginOffset = Offset(
                                      (isIncoming ? 0.22 : -0.22) *
                                          _monthDirection,
                                      0,
                                    );
                                    return SlideTransition(
                                      position: Tween<Offset>(
                                        begin: beginOffset,
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      ),
                                    );
                                  },
                                  child: KeyedSubtree(
                                    key: monthKey,
                                    child: DailyOverviewBody(
                                      baseCurrency: baseCurrency,
                                      fxTable: fxTable,
                                      selectedMonth: selectedMonth,
                                      isPrivate: isPrivate,
                                      onTogglePrivacy: () => ref
                                          .read(privacyModeProvider.notifier)
                                          .state = !isPrivate,
                                      periodSummary: period,
                                      dailyAccounts: workspaceAccounts,
                                      expenseRollups: rollups,
                                      transactions:
                                          recentTxAsync.valueOrNull ??
                                              const <LedgerTransaction>[],
                                      accountNames: accountNames,
                                      categoryNames: categoryNames,
                                      onManageAccounts: () {
                                        ref
                                            .read(
                                              accountsFilterProvider.notifier,
                                            )
                                            .state = AccountsFilter.daily;
                                        ref
                                            .read(homeTabIndexProvider.notifier)
                                            .state = 2;
                                      },
                                      onExploreCategories: () {
                                        ref
                                            .read(
                                              categoryExplorerScopeProvider
                                                  .notifier,
                                            )
                                            .state = CategoryExplorerScope.expenses;
                                        ref
                                            .read(homeTabIndexProvider.notifier)
                                            .state = 1;
                                      },
                                      onSelectCategory: (r) =>
                                          _pushCategory(context, r.category.id),
                                      onOpenHistory: () => _pushHistory(context),
                                      onTapTransaction: (tx) =>
                                          _pushDetail(context, tx),
                                      onEditTransaction: (tx) =>
                                          showEditTransactionDialog(
                                        context,
                                        ref,
                                        tx,
                                      ),
                                      onDeleteTransaction: (tx) =>
                                          confirmDeleteTransaction(
                                        context,
                                        ref,
                                        tx,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }

                        final buyingPowerBase = _computeBuyingPowerBase(
                          accounts: selectedAccountId == null
                              ? workspaceAccounts
                              : workspaceAccounts
                                  .where((a) => a.account.id == selectedAccountId)
                                  .toList(growable: false),
                          fxTable: fxTable,
                          baseCurrency: baseCurrency,
                        );
                        return InvestmentOverviewBody(
                          baseCurrency: baseCurrency,
                          fxTable: fxTable,
                          isPrivate: isPrivate,
                          onTogglePrivacy: () => ref
                              .read(privacyModeProvider.notifier)
                              .state = !isPrivate,
                          buyingPowerBaseMinor: buyingPowerBase,
                          brokerageAccounts: workspaceAccounts,
                          investmentRollups: rollups,
                          transactions: recentTxAsync.valueOrNull ??
                              const <LedgerTransaction>[],
                          accountNames: accountNames,
                          categoryNames: categoryNames,
                          onManageAccounts: () {
                            ref.read(accountsFilterProvider.notifier).state =
                                AccountsFilter.investment;
                            ref.read(homeTabIndexProvider.notifier).state = 2;
                          },
                          onExploreCategories: () {
                            ref
                                .read(categoryExplorerScopeProvider.notifier)
                                .state = CategoryExplorerScope.investments;
                            ref.read(homeTabIndexProvider.notifier).state = 1;
                          },
                          onSelectCategory: (r) =>
                              _pushCategory(context, r.category.id),
                          onOpenHistory: () => _pushHistory(context),
                          onTapTransaction: (tx) => _pushDetail(context, tx),
                          onEditTransaction: (tx) =>
                              showEditTransactionDialog(context, ref, tx),
                          onDeleteTransaction: (tx) =>
                              confirmDeleteTransaction(context, ref, tx),
                        );
                      },
                    ),
                  ],
                ),
              ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _computeBuyingPowerBase({
    required List<AccountWithBalance> accounts,
    required FxRateTable fxTable,
    required String baseCurrency,
  }) {
    var total = 0;
    for (final item in accounts) {
      total += fxTable
          .convertMinor(
            amountMinor: item.cashBalanceMinor,
            fromCurrency: item.account.currency,
            toCurrency: baseCurrency,
          )
          .amountMinor;
    }
    return total;
  }

  void _pushCategory(BuildContext context, String categoryId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryExplorerScreen(categoryId: categoryId),
      ),
    );
  }

  void _pushHistory(BuildContext context) {
    ref.read(historyCategoryFilterProvider.notifier).state = null;
    ref.read(historyCategoryFiltersProvider.notifier).state = const {};
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TransactionsHistoryScreen(),
      ),
    );
  }

  void _pushDetail(BuildContext context, LedgerTransaction tx) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransactionDetailScreen(transaction: tx),
      ),
    );
  }
}

class _OverviewStickyHeader extends StatelessWidget {
  const _OverviewStickyHeader({
    required this.baseCurrency,
    required this.scope,
    required this.selectedMonth,
    required this.canGoNextMonth,
    required this.dueCount,
    required this.onSelectCurrency,
    required this.onOpenRecurring,
    required this.onOpenSettings,
    required this.onScopeChanged,
    required this.onPrevMonth,
    required this.onNextMonth,
  });

  final String baseCurrency;
  final DashboardScope scope;
  final DateTime selectedMonth;
  final bool canGoNextMonth;
  final int dueCount;
  final ValueChanged<String> onSelectCurrency;
  final VoidCallback onOpenRecurring;
  final VoidCallback onOpenSettings;
  final ValueChanged<DashboardScope> onScopeChanged;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final prevMonth = DateTime.utc(selectedMonth.year, selectedMonth.month - 1, 1);
    final nextMonth = DateTime.utc(selectedMonth.year, selectedMonth.month + 1, 1);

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
              PopupMenuButton<String>(
                tooltip: 'Switch base currency',
                initialValue: baseCurrency,
                onSelected: onSelectCurrency,
                itemBuilder: (_) => DashboardScreen._supportedCurrencies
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
              const Spacer(),
              _HeaderIconSquare(
                icon: Icons.event_repeat_outlined,
                tooltip: 'Scheduled Records',
                badgeCount: dueCount,
                onTap: onOpenRecurring,
              ),
              const SizedBox(width: AppSpacing.xs),
              _HeaderIconSquare(
                icon: Icons.settings_outlined,
                tooltip: 'Settings',
                onTap: onOpenSettings,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          LedgerSegmentedControl<DashboardScope>(
            options: const [
              LedgerSegmentOption(
                value: DashboardScope.expenses,
                label: 'Daily Expenses',
              ),
              LedgerSegmentOption(
                value: DashboardScope.investments,
                label: 'Investments',
              ),
            ],
            selected: scope,
            onChanged: onScopeChanged,
          ),
          if (scope == DashboardScope.expenses) ...[
            const SizedBox(height: AppSpacing.sm),
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (details) {
                final v = details.primaryVelocity ?? 0;
                if (v > 200) onPrevMonth();
                if (v < -200 && canGoNextMonth) onNextMonth();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: onPrevMonth,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      icon: Icon(
                        Icons.chevron_left,
                        size: 20,
                        color: colors.onSurfaceMuted,
                      ),
                      tooltip: 'Previous Month',
                    ),
                    Flexible(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        child: Row(
                          key: ValueKey(
                            'hdr-${selectedMonth.year}-${selectedMonth.month}',
                          ),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateFormat('MMM y').format(prevMonth),
                              style: AppTypography.labelSm(
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Text(
                              DateFormat('MMMM y').format(selectedMonth),
                              style: AppTypography.labelLg(
                                color: colors.onSurface,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Text(
                              DateFormat('MMM y').format(nextMonth),
                              style: AppTypography.labelSm(
                                color: canGoNextMonth
                                    ? colors.onSurfaceMuted
                                    : colors.onSurfaceFaint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: canGoNextMonth ? onNextMonth : null,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      icon: Icon(
                        Icons.chevron_right,
                        size: 20,
                        color: canGoNextMonth
                            ? colors.onSurfaceMuted
                            : colors.onSurfaceFaint,
                      ),
                      tooltip: 'Next Month',
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderIconSquare extends StatelessWidget {
  const _HeaderIconSquare({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.regular),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.regular),
            border: Border.all(color: colors.outline, width: 1),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: 18, color: colors.onSurfaceMuted),
              if (badgeCount > 0)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.warning,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
