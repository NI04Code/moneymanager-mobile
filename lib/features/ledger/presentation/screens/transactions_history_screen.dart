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
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/transaction_detail_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/category_picker_sheet.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transaction_actions.dart';

class TransactionsHistoryScreen extends ConsumerStatefulWidget {
  const TransactionsHistoryScreen({super.key});

  @override
  ConsumerState<TransactionsHistoryScreen> createState() =>
      _TransactionsHistoryScreenState();
}

class _TransactionsHistoryScreenState
    extends ConsumerState<TransactionsHistoryScreen> {
  double _dragOffsetX = 0;
  bool _isDragging = false;
  int _slideDirection = 1;

  void _stepPeriod({
    required HistoryTimeframe timeframe,
    required DateTime anchor,
    required int delta,
  }) {
    if (timeframe == HistoryTimeframe.all || delta == 0) return;
    setState(() {
      _slideDirection = delta > 0 ? 1 : -1;
      _dragOffsetX = 0;
      _isDragging = false;
    });
    ref.read(historyAnchorDateProvider.notifier).state = stepHistoryAnchor(
      anchor,
      timeframe,
      delta,
    );
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final delta = details.primaryDelta ?? 0;
    setState(() {
      _isDragging = true;
      _dragOffsetX = (_dragOffsetX + delta).clamp(-48.0, 48.0);
    });
  }

  void _onDragEnd(
    DragEndDetails details,
    HistoryTimeframe timeframe,
    DateTime anchor,
  ) {
    final velocity = details.primaryVelocity ?? 0;
    // Matches Dashboard: swipe right (delta > 0) -> period - 1; swipe left (delta < 0) -> period + 1.
    if (velocity > 240 || _dragOffsetX > 36) {
      _stepPeriod(timeframe: timeframe, anchor: anchor, delta: -1);
      return;
    }
    if (velocity < -240 || _dragOffsetX < -36) {
      _stepPeriod(timeframe: timeframe, anchor: anchor, delta: 1);
      return;
    }
    setState(() {
      _isDragging = false;
      _dragOffsetX = 0;
    });
  }

  Future<void> _pickCustomRange({
    required DateTime initialStart,
    required DateTime initialEnd,
  }) async {
    final now = DateTime.now();
    final maxDate = DateTime(now.year + 1, 12, 31);
    final safeStart = initialStart.isAfter(maxDate) ? now : initialStart;
    final safeEnd = initialEnd.isBefore(safeStart)
        ? safeStart
        : (initialEnd.isAfter(maxDate) ? maxDate : initialEnd);

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: maxDate,
      initialDateRange: DateTimeRange(start: safeStart, end: safeEnd),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dragOffsetX = 0;
      _isDragging = false;
    });
    ref.read(historyCustomRangeProvider.notifier).state = (
      start: picked.start,
      end: picked.end,
    );
    ref.read(historyTimeframeProvider.notifier).state = HistoryTimeframe.custom;
  }

  Future<void> _pickCategoryFilters(
    List<Category> categories,
    Set<String> currentSelection,
  ) async {
    final picked = await CategoryPickerSheet.showMulti(
      context,
      title: 'Categories',
      categories: categories,
      selectedCategoryIds: currentSelection,
    );
    if (picked == null || !mounted) return;
    if (picked.isEmpty) {
      ref.read(historyCategoryFilterProvider.notifier).state = null;
      ref.read(historyCategoryFiltersProvider.notifier).state = const {};
    } else if (picked.length == 1) {
      ref.read(historyCategoryFilterProvider.notifier).state = picked.first;
      ref.read(historyCategoryFiltersProvider.notifier).state = const {};
    } else {
      ref.read(historyCategoryFilterProvider.notifier).state = null;
      ref.read(historyCategoryFiltersProvider.notifier).state = picked;
    }
  }

  void _clearCategoryFilters() {
    ref.read(historyCategoryFilterProvider.notifier).state = null;
    ref.read(historyCategoryFiltersProvider.notifier).state = const {};
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final timeframe = ref.watch(historyTimeframeProvider);
    final anchor = ref.watch(historyAnchorDateProvider);
    final customRange = ref.watch(historyCustomRangeProvider);
    final typeFilter = ref.watch(historyTypeFilterProvider);
    final categoryFilterId = ref.watch(historyCategoryFilterProvider);
    final categoryFilterIds = ref.watch(historyCategoryFiltersProvider);
    final selectedCategoryIds = categoryFilterIds.isNotEmpty
        ? categoryFilterIds
        : (categoryFilterId != null ? {categoryFilterId} : const <String>{});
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
    final categoryNames = buildCategoryPathLabels(categories);
    final categorySlashNames = buildCategoryPathLabels(
      categories,
      separator: ' / ',
    );
    final canSwipe = timeframe != HistoryTimeframe.all &&
        timeframe != HistoryTimeframe.custom;
    final periodWindow = computeHistoryPeriodWindow(
      timeframe,
      anchor,
      customRange: customRange,
    );
    final periodKey = ValueKey(
      '${timeframe.name}-${periodWindow.startLocal.toIso8601String()}-${periodWindow.endInclusiveLocal.toIso8601String()}',
    );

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
                      const SizedBox(width: AppSpacing.xs),
                      Tooltip(
                        message: 'Select Date Range',
                        child: InkWell(
                          onTap: () => _pickCustomRange(
                            initialStart: periodWindow.startLocal,
                            initialEnd: periodWindow.endInclusiveLocal,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppRadius.regular),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: timeframe == HistoryTimeframe.custom
                                  ? colors.primaryContainer
                                  : colors.surfaceElevated,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.regular),
                              border: Border.all(
                                color: timeframe == HistoryTimeframe.custom
                                    ? colors.primary
                                    : colors.outline,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.date_range_outlined,
                              size: 18,
                              color: timeframe == HistoryTimeframe.custom
                                  ? colors.primary
                                  : colors.onSurfaceMuted,
                            ),
                          ),
                        ),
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
                    onChanged: (next) {
                      setState(() {
                        _dragOffsetX = 0;
                        _isDragging = false;
                      });
                      ref.read(historyTimeframeProvider.notifier).state = next;
                    },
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
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                            onTap: categories.isEmpty
                                ? null
                                : () => _pickCategoryFilters(
                                      categories,
                                      selectedCategoryIds,
                                    ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      selectedCategoryIds.isEmpty
                                          ? 'All categories'
                                          : selectedCategoryIds
                                              .map(
                                                (id) =>
                                                    categorySlashNames[id] ??
                                                    'Category',
                                              )
                                              .join(', '),
                                      style: AppTypography.bodySm(
                                        color: selectedCategoryIds.isEmpty
                                            ? colors.onSurfaceMuted
                                            : colors.primary,
                                        fontWeight: selectedCategoryIds.isEmpty
                                            ? FontWeight.w400
                                            : FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (selectedCategoryIds.isEmpty) ...[
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down,
                                      size: 16,
                                      color: colors.onSurfaceMuted,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (selectedCategoryIds.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.xs),
                          InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.xs),
                            onTap: _clearCategoryFilters,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragUpdate: canSwipe ? _onDragUpdate : null,
                onHorizontalDragEnd: canSwipe
                    ? (d) => _onDragEnd(d, timeframe, anchor)
                    : null,
                onHorizontalDragCancel: canSwipe
                    ? () => setState(() {
                          _isDragging = false;
                          _dragOffsetX = 0;
                        })
                    : null,
                child: txAsync.when(
                  skipLoadingOnReload: true,
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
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
                    final content = ListView(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                        AppSpacing.pageMargin,
                        AppSpacing.xl + AppSpacing.screenBottomInset(context),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _PeriodNavigationHeader(
                            periodLabel: _periodLabel(
                              timeframe,
                              anchor,
                              customRange: customRange,
                            ),
                            onTapLabel: () => _pickCustomRange(
                              initialStart: periodWindow.startLocal,
                              initialEnd: periodWindow.endInclusiveLocal,
                            ),
                            onPrevious: canSwipe
                                ? () => _stepPeriod(
                                      timeframe: timeframe,
                                      anchor: anchor,
                                      delta: -1,
                                    )
                                : null,
                            onNext: canSwipe
                                ? () => _stepPeriod(
                                      timeframe: timeframe,
                                      anchor: anchor,
                                      delta: 1,
                                    )
                                : null,
                          ),
                        ),
                        _PeriodSummaryCard(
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
                            const SizedBox(height: AppSpacing.md),
                          ],
                      ],
                    );

                    if (!canSwipe) return content;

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
                          duration: const Duration(milliseconds: 240),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            final isIncoming = child.key == periodKey;
                            final beginOffset = Offset(
                              (isIncoming ? 0.22 : -0.22) * _slideDirection,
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
                            key: periodKey,
                            child: content,
                          ),
                        ),
                      ),
                    );
                  },
                ),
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
    final yesterdayStart = DateTime(now.year, now.month, now.day - 1);

    final byDay = <DateTime, List<LedgerTransaction>>{};
    for (final tx in items) {
      final local = tx.occurredAt.toLocal();
      final day = DateTime(local.year, local.month, local.day);
      byDay.putIfAbsent(day, () => []).add(tx);
    }

    final sortedDays = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
    return sortedDays.map((day) {
      final formatted = DateFormat('EEE, MMM d, y').format(day).toUpperCase();
      final String label;
      if (day == todayStart) {
        label = 'TODAY · ${DateFormat('MMM d, y').format(day).toUpperCase()}';
      } else if (day == yesterdayStart) {
        label =
            'YESTERDAY · ${DateFormat('MMM d, y').format(day).toUpperCase()}';
      } else {
        label = formatted;
      }
      return (label: label, items: byDay[day]!);
    }).toList(growable: false);
  }

  String _periodLabel(
    HistoryTimeframe tf,
    DateTime anchor, {
    HistoryDateRange? customRange,
  }) {
    final w = computeHistoryPeriodWindow(
      tf,
      anchor,
      customRange: customRange,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return switch (tf) {
      HistoryTimeframe.daily => w.startLocal == today
          ? 'TODAY · ${DateFormat('EEE, MMM d, y').format(w.startLocal).toUpperCase()}'
          : DateFormat('EEE, MMM d, y').format(w.startLocal).toUpperCase(),
      HistoryTimeframe.weekly => _formatWeekRange(
          w.startLocal,
          w.endInclusiveLocal,
        ),
      HistoryTimeframe.monthly =>
        DateFormat('MMMM y').format(w.startLocal).toUpperCase(),
      HistoryTimeframe.yearly => DateFormat('y').format(w.startLocal),
      HistoryTimeframe.all => 'ALL TIME',
      HistoryTimeframe.custom => w.startLocal == w.endInclusiveLocal
          ? DateFormat('EEE, MMM d, y').format(w.startLocal).toUpperCase()
          : _formatWeekRange(w.startLocal, w.endInclusiveLocal),
    };
  }

  String _formatWeekRange(DateTime start, DateTime end) {
    if (start.year == end.year && start.month == end.month) {
      return '${DateFormat('MMM d').format(start)} – ${DateFormat('d, y').format(end)}'
          .toUpperCase();
    }
    if (start.year == end.year) {
      return '${DateFormat('MMM d').format(start)} – ${DateFormat('MMM d, y').format(end)}'
          .toUpperCase();
    }
    return '${DateFormat('MMM d, y').format(start)} – ${DateFormat('MMM d, y').format(end)}'
        .toUpperCase();
  }
}

class _PeriodNavigationHeader extends StatelessWidget {
  const _PeriodNavigationHeader({
    required this.periodLabel,
    this.onTapLabel,
    this.onPrevious,
    this.onNext,
  });

  final String periodLabel;
  final VoidCallback? onTapLabel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        if (onPrevious != null)
          IconButton(
            onPressed: onPrevious,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: Icon(
              Icons.chevron_left,
              size: 20,
              color: colors.onSurfaceMuted,
            ),
            tooltip: 'Previous period',
          ),
        Expanded(
          child: InkWell(
            onTap: onTapLabel,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 4,
                horizontal: AppSpacing.xs,
              ),
              child: Text(
                periodLabel,
                textAlign:
                    onPrevious != null ? TextAlign.center : TextAlign.left,
                style: AppTypography.labelLg(
                  color: colors.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        if (onNext != null)
          IconButton(
            onPressed: onNext,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: Icon(
              Icons.chevron_right,
              size: 20,
              color: colors.onSurfaceMuted,
            ),
            tooltip: 'Next period',
          ),
      ],
    );
  }
}

class _PeriodSummaryCard extends StatelessWidget {
  const _PeriodSummaryCard({
    required this.baseCurrency,
    required this.inflowMinor,
    required this.outflowMinor,
  });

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
          Text(
            'Net Movement',
            style: AppTypography.labelSm(color: colors.onSurfaceMuted),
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
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final List<LedgerTransaction> transactions;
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
              onTap: () => onTap(transactions[i]),
              onEdit: () => onEdit(transactions[i]),
              onDelete: () => onDelete(transactions[i]),
            ),
          ],
        ],
      ),
    );
  }
}
