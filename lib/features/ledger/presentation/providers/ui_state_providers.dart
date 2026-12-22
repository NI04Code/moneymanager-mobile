import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/workspace/app_workspace.dart';

export 'package:moneymanager_mobile/core/workspace/app_workspace.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';

/// Active tab index in [HomeShell] (0: Overview, 1: Categories, 2: Accounts, 3: Analytics).
final homeTabIndexProvider = StateProvider<int>((ref) => 0);

/// Global privacy mask toggle (`visibility` / `visibility_off`) across screens.
final privacyModeProvider = StateProvider<bool>((ref) => false);

/// Global active workspace synchronized across Overview, Categories,
/// Analytics, and `+ Record` creation flows.
final activeWorkspaceProvider = StateProvider<AppWorkspace>(
  (ref) => AppWorkspace.dailyExpenses,
);

/// Updates the active global workspace and resets Overview account filter.
void switchWorkspace(WidgetRef ref, AppWorkspace next) {
  if (ref.read(activeWorkspaceProvider) != next) {
    ref.read(activeWorkspaceProvider.notifier).state = next;
    ref.read(dashboardAccountFilterProvider.notifier).state = null;
  }
}

/// Selected calendar month (1st day marker) on Daily Overview (capped at +1 month).
final selectedDailyMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, 1);
});

/// Selected account filter on Overview (`null` = All Accounts in active workspace).
final dashboardAccountFilterProvider = StateProvider<String?>((ref) => null);

enum AccountsFilter { all, daily, investment, archived }

final accountsFilterProvider =
    StateProvider<AccountsFilter>((ref) => AccountsFilter.all);

enum HistoryTimeframe { daily, weekly, monthly, yearly, all, custom }

typedef HistoryDateRange = ({DateTime start, DateTime end});

enum HistoryTypeFilter { all, income, expense, transfer, trade }

final historyTimeframeProvider =
    StateProvider<HistoryTimeframe>((ref) => HistoryTimeframe.monthly);

/// Selected calendar anchor date used by Record History for Daily, Weekly,
/// Monthly, and Yearly period navigation.
final historyAnchorDateProvider = StateProvider<DateTime>(
  (ref) => DateTime.now(),
);

/// Selected inclusive local date range when [historyTimeframeProvider] is
/// [HistoryTimeframe.custom].
final historyCustomRangeProvider = StateProvider<HistoryDateRange?>(
  (ref) => null,
);

final historyTypeFilterProvider =
    StateProvider<HistoryTypeFilter>((ref) => HistoryTypeFilter.all);

/// Optional single-category subtree filter in Record History (`null` = all categories).
final historyCategoryFilterProvider = StateProvider<String?>((ref) => null);

/// Optional multi-category filter in Record History (empty = fallback to single or all).
final historyCategoryFiltersProvider =
    StateProvider<Set<String>>((ref) => const {});

/// Steps [current] by [delta] units of [timeframe], clamping end-of-month and
/// leap-day transitions cleanly.
DateTime stepHistoryAnchor(
  DateTime current,
  HistoryTimeframe timeframe,
  int delta,
) {
  switch (timeframe) {
    case HistoryTimeframe.daily:
      return DateTime(current.year, current.month, current.day + delta);
    case HistoryTimeframe.weekly:
      return DateTime(current.year, current.month, current.day + (7 * delta));
    case HistoryTimeframe.monthly:
      final monthStart = DateTime(current.year, current.month + delta, 1);
      final lastDay = DateTime(monthStart.year, monthStart.month + 1, 0).day;
      return DateTime(
        monthStart.year,
        monthStart.month,
        current.day.clamp(1, lastDay),
      );
    case HistoryTimeframe.yearly:
      final targetYear = current.year + delta;
      final lastDay = DateTime(targetYear, current.month + 1, 0).day;
      return DateTime(
        targetYear,
        current.month,
        current.day.clamp(1, lastDay),
      );
    case HistoryTimeframe.all:
    case HistoryTimeframe.custom:
      return current;
  }
}

/// Computes the exact UTC `[fromUtc, toUtc)` query range and local inclusive
/// display bounds for [timeframe] anchored on [anchor] (or [customRange]).
({
  DateTime? fromUtc,
  DateTime? toUtc,
  DateTime startLocal,
  DateTime endInclusiveLocal,
}) computeHistoryPeriodWindow(
  HistoryTimeframe timeframe,
  DateTime anchor, {
  HistoryDateRange? customRange,
}) {
  final day = DateTime(anchor.year, anchor.month, anchor.day);
  switch (timeframe) {
    case HistoryTimeframe.daily:
      final next = DateTime(day.year, day.month, day.day + 1);
      return (
        fromUtc: day.toUtc(),
        toUtc: next.toUtc(),
        startLocal: day,
        endInclusiveLocal: day,
      );
    case HistoryTimeframe.weekly:
      final weekStart = day.subtract(Duration(days: day.weekday - 1));
      final nextWeek = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day + 7,
      );
      final weekEnd = DateTime(
        weekStart.year,
        weekStart.month,
        weekStart.day + 6,
      );
      return (
        fromUtc: weekStart.toUtc(),
        toUtc: nextWeek.toUtc(),
        startLocal: weekStart,
        endInclusiveLocal: weekEnd,
      );
    case HistoryTimeframe.monthly:
      final monthStart = DateTime(day.year, day.month, 1);
      final nextMonth = DateTime(day.year, day.month + 1, 1);
      final monthEnd = DateTime(day.year, day.month + 1, 0);
      return (
        fromUtc: monthStart.toUtc(),
        toUtc: nextMonth.toUtc(),
        startLocal: monthStart,
        endInclusiveLocal: monthEnd,
      );
    case HistoryTimeframe.yearly:
      final yearStart = DateTime(day.year, 1, 1);
      final nextYear = DateTime(day.year + 1, 1, 1);
      final yearEnd = DateTime(day.year, 12, 31);
      return (
        fromUtc: yearStart.toUtc(),
        toUtc: nextYear.toUtc(),
        startLocal: yearStart,
        endInclusiveLocal: yearEnd,
      );
    case HistoryTimeframe.all:
      return (
        fromUtc: null,
        toUtc: null,
        startLocal: day,
        endInclusiveLocal: day,
      );
    case HistoryTimeframe.custom:
      final rawStart = customRange?.start ?? day;
      final rawEnd = customRange?.end ?? day;
      final sDay = DateTime(rawStart.year, rawStart.month, rawStart.day);
      final eDay = DateTime(rawEnd.year, rawEnd.month, rawEnd.day);
      final start = sDay.isAfter(eDay) ? eDay : sDay;
      final end = sDay.isAfter(eDay) ? sDay : eDay;
      final nextDay = DateTime(end.year, end.month, end.day + 1);
      return (
        fromUtc: start.toUtc(),
        toUtc: nextDay.toUtc(),
        startLocal: start,
        endInclusiveLocal: end,
      );
  }
}

enum AnalyticsTimeframe { oneWeek, oneMonth, sixMonths, oneYear, fiveYears, all }

final analyticsTimeframeProvider =
    StateProvider<AnalyticsTimeframe>((ref) => AnalyticsTimeframe.sixMonths);

final _overviewRootCategoryRollupsFamily = StreamProvider.family<
    List<CategoryRollup>, ({DateTime monthStart, String? accountId})>(
  (ref, args) {
    final baseCurrency =
        ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
    return ref.watch(categoryRepositoryProvider).watchRootCategoryRollups(
          baseCurrency: baseCurrency,
          accountId: args.accountId,
          monthStart: args.monthStart,
        );
  },
);

/// Root category rollups filtered by the active account & month on DashboardScreen.
final overviewCategoryRollupsProvider =
    Provider<AsyncValue<List<CategoryRollup>>>((ref) {
  final accountId = ref.watch(dashboardAccountFilterProvider);
  final monthStart = ref.watch(selectedDailyMonthProvider);
  final now = DateTime.now();
  if (accountId == null &&
      monthStart.year == now.year &&
      monthStart.month == now.month) {
    return ref.watch(rootCategoryRollupsProvider);
  }
  return ref.watch(
    _overviewRootCategoryRollupsFamily(
      (monthStart: monthStart, accountId: accountId),
    ),
  );
});

/// Monthly Daily cashflow + carry-over liquidity for selected month & account.
final overviewDailyPeriodProvider =
    Provider<AsyncValue<DailyCashFlowSummary>>((ref) {
  final monthStart = ref.watch(selectedDailyMonthProvider);
  final accountId = ref.watch(dashboardAccountFilterProvider);
  return ref.watch(
    dailyCashFlowPeriodFamily((monthStart: monthStart, accountId: accountId)),
  );
});

final filteredOverviewTransactionsProvider =
    StreamProvider<List<LedgerTransaction>>((ref) {
  final accountId = ref.watch(dashboardAccountFilterProvider);
  final workspace = ref.watch(activeWorkspaceProvider);
  final monthStart = ref.watch(selectedDailyMonthProvider);
  final localMonthStart =
      DateTime(monthStart.year, monthStart.month, 1).toUtc();
  final localNextMonth =
      DateTime(monthStart.year, monthStart.month + 1, 1).toUtc();

  final targetAccountType = workspace == AppWorkspace.dailyExpenses
      ? AccountType.daily
      : AccountType.investment;
  final workspaceIdsKey = ref.watch(
    accountsWithBalancesProvider.select(
      (asyncAccounts) => (asyncAccounts.valueOrNull ?? const [])
          .where((a) => a.account.accountType == targetAccountType)
          .map((a) => a.account.id)
          .join(','),
    ),
  );
  final workspaceAccountIds = workspaceIdsKey.isEmpty
      ? const <String>{}
      : workspaceIdsKey.split(',').toSet();

  final types = workspace == AppWorkspace.dailyExpenses
      ? const {
          TransactionType.deposit,
          TransactionType.withdrawal,
          TransactionType.accountTransfer,
          TransactionType.categoryReallocation,
          TransactionType.balanceAdjustment,
        }
      : const {
          TransactionType.assetBuy,
          TransactionType.assetSell,
          TransactionType.dividend,
          TransactionType.deposit,
          TransactionType.accountTransfer,
        };

  return ref
      .watch(ledgerRepositoryProvider)
      .watchTransactions(
        from: workspace == AppWorkspace.dailyExpenses ? localMonthStart : null,
        to: workspace == AppWorkspace.dailyExpenses ? localNextMonth : null,
        accountId: accountId,
        types: types,
        limit: accountId == null ? 200 : 20,
      )
      .map(
        (list) => accountId != null
            ? list.take(12).toList(growable: false)
            : list
                .where(
                  (tx) => tx.entries
                      .any((e) => workspaceAccountIds.contains(e.accountId)),
                )
                .take(12)
                .toList(growable: false),
      );
});

final filteredHistoryTransactionsProvider =
    StreamProvider<List<LedgerTransaction>>((ref) {
  final tf = ref.watch(historyTimeframeProvider);
  final anchor = ref.watch(historyAnchorDateProvider);
  final customRange = ref.watch(historyCustomRangeProvider);
  final typeFilter = ref.watch(historyTypeFilterProvider);
  final categoryFilterId = ref.watch(historyCategoryFilterProvider);
  final categoryFilterIds = ref.watch(historyCategoryFiltersProvider);
  final effectiveCategoryIds = categoryFilterIds.isNotEmpty
      ? categoryFilterIds
      : (categoryFilterId != null ? {categoryFilterId} : const <String>{});
  final categories =
      ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];
  final expandedAllowedIds = expandCategorySubtrees(
    effectiveCategoryIds,
    categories,
  );
  final window = computeHistoryPeriodWindow(
    tf,
    anchor,
    customRange: customRange,
  );

  final Set<TransactionType>? types = switch (typeFilter) {
    HistoryTypeFilter.all => null,
    HistoryTypeFilter.income => const {TransactionType.deposit},
    HistoryTypeFilter.expense => const {TransactionType.withdrawal},
    HistoryTypeFilter.transfer => const {
        TransactionType.accountTransfer,
        TransactionType.categoryReallocation,
        TransactionType.balanceAdjustment,
      },
    HistoryTypeFilter.trade => const {
        TransactionType.assetBuy,
        TransactionType.assetSell,
        TransactionType.dividend,
      },
  };

  return ref
      .watch(ledgerRepositoryProvider)
      .watchTransactions(
        from: window.fromUtc,
        to: window.toUtc,
        categoryId:
            effectiveCategoryIds.length == 1 ? effectiveCategoryIds.first : null,
        types: types,
        limit: 500,
      )
      .map(
        (list) => expandedAllowedIds.isEmpty
            ? list
            : list
                .where(
                  (tx) => tx.entries.any(
                    (e) =>
                        e.categoryId != null &&
                        expandedAllowedIds.contains(e.categoryId),
                  ),
                )
                .toList(growable: false),
      );
});

({int? monthsBack, int? daysBack}) _windowFor(AnalyticsTimeframe tf) =>
    switch (tf) {
      AnalyticsTimeframe.oneWeek => (monthsBack: null, daysBack: 7),
      AnalyticsTimeframe.oneMonth => (monthsBack: null, daysBack: 30),
      AnalyticsTimeframe.sixMonths => (monthsBack: 6, daysBack: null),
      AnalyticsTimeframe.oneYear => (monthsBack: 12, daysBack: null),
      AnalyticsTimeframe.fiveYears => (monthsBack: 60, daysBack: null),
      AnalyticsTimeframe.all => (monthsBack: null, daysBack: null),
    };

final segregatedDailyAnalyticsProvider =
    Provider<AsyncValue<DailyAnalyticsSummary>>((ref) {
  final window = _windowFor(ref.watch(analyticsTimeframeProvider));
  return ref.watch(dailyAnalyticsFamily(window));
});

final segregatedInvestmentAnalyticsProvider =
    Provider<AsyncValue<InvestmentAnalyticsSummary>>((ref) {
  final window = _windowFor(ref.watch(analyticsTimeframeProvider));
  return ref.watch(investmentAnalyticsFamily(window));
});

/// Pure-Dart FX rate lookup table derived from cached SQLite FX rates.
final fxRateTableProvider = Provider<FxRateTable>((ref) {
  final rates = ref.watch(allFxRatesProvider).valueOrNull ?? const <FxRate>[];
  return FxRateTable(
    rates
        .map(
          (r) => (
            base: r.baseCurrency,
            quote: r.quoteCurrency,
            rate: r.rate,
          ),
        )
        .toList(growable: false),
  );
});

/// Persists the selected display [currency] and triggers a background FX refresh
/// so foreign-currency balances convert immediately when online.
Future<void> setBaseCurrencyAndSync(WidgetRef ref, String currency) async {
  await ref.read(marketCacheRepositoryProvider).setBaseCurrency(currency);
  unawaited(ref.read(priceSyncServiceProvider).syncIfStale(force: true));
}
