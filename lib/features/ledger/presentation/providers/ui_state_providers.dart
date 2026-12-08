import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';

/// Active tab index in [HomeShell] (0: Overview, 1: Categories, 2: Accounts, 3: Analytics).
final homeTabIndexProvider = StateProvider<int>((ref) => 0);

/// Global privacy mask toggle (`visibility` / `visibility_off`) across screens.
final privacyModeProvider = StateProvider<bool>((ref) => false);

enum DashboardScope { expenses, investments }

/// Active workspace switcher on Overview (`Daily` | `Investments`).
final dashboardScopeProvider =
    StateProvider<DashboardScope>((ref) => DashboardScope.expenses);

/// Selected calendar month (1st day UTC) on Daily Overview (capped at +1 month).
final selectedDailyMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now().toUtc();
  return DateTime.utc(now.year, now.month, 1);
});

/// Selected account filter on Overview (`null` = All Accounts in active workspace).
final dashboardAccountFilterProvider = StateProvider<String?>((ref) => null);

enum AccountsFilter { all, daily, investment }

final accountsFilterProvider =
    StateProvider<AccountsFilter>((ref) => AccountsFilter.all);

enum HistoryTimeframe { daily, weekly, monthly, yearly, all }

enum HistoryTypeFilter { all, income, expense, transfer, trade }

final historyTimeframeProvider =
    StateProvider<HistoryTimeframe>((ref) => HistoryTimeframe.monthly);

final historyTypeFilterProvider =
    StateProvider<HistoryTypeFilter>((ref) => HistoryTypeFilter.all);

enum AnalyticsTimeframe { sixMonths, oneYear, all }

enum AnalyticsScope { cashflow, investments }

final analyticsTimeframeProvider =
    StateProvider<AnalyticsTimeframe>((ref) => AnalyticsTimeframe.sixMonths);

final analyticsScopeProvider =
    StateProvider<AnalyticsScope>((ref) => AnalyticsScope.cashflow);

enum CategoryExplorerScope { expenses, investments }

final categoryExplorerScopeProvider = StateProvider<CategoryExplorerScope>(
  (ref) => CategoryExplorerScope.expenses,
);

final _accountRootCategoryRollupsFamily =
    StreamProvider.family<List<CategoryRollup>, String>((ref, accountId) {
  final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
  return ref.watch(categoryRepositoryProvider).watchRootCategoryRollups(
        baseCurrency: baseCurrency,
        accountId: accountId,
      );
});

/// Root category rollups filtered by the active account pill on DashboardScreen.
final overviewCategoryRollupsProvider =
    Provider<AsyncValue<List<CategoryRollup>>>((ref) {
  final accountId = ref.watch(dashboardAccountFilterProvider);
  if (accountId == null) {
    return ref.watch(rootCategoryRollupsProvider);
  }
  return ref.watch(_accountRootCategoryRollupsFamily(accountId));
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
  final scope = ref.watch(dashboardScopeProvider);
  final monthStart = ref.watch(selectedDailyMonthProvider);
  final nextMonth = monthStart.month == 12
      ? DateTime.utc(monthStart.year + 1, 1, 1)
      : DateTime.utc(monthStart.year, monthStart.month + 1, 1);

  final accounts =
      ref.watch(accountsWithBalancesProvider).valueOrNull ?? const [];
  final workspaceAccountIds = accounts
      .where(
        (a) =>
            a.account.accountType ==
            (scope == DashboardScope.expenses
                ? AccountType.daily
                : AccountType.investment),
      )
      .map((a) => a.account.id)
      .toSet();

  final types = scope == DashboardScope.expenses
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
        from: scope == DashboardScope.expenses ? monthStart : null,
        to: scope == DashboardScope.expenses ? nextMonth : null,
        accountId: accountId,
        types: types,
        limit: 20,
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
  final typeFilter = ref.watch(historyTypeFilterProvider);
  final now = DateTime.now().toUtc();

  final DateTime? from = switch (tf) {
    HistoryTimeframe.daily => DateTime.utc(now.year, now.month, now.day),
    HistoryTimeframe.weekly =>
      DateTime.utc(now.year, now.month, now.day).subtract(
        Duration(days: now.weekday - 1),
      ),
    HistoryTimeframe.monthly => DateTime.utc(now.year, now.month, 1),
    HistoryTimeframe.yearly => DateTime.utc(now.year, 1, 1),
    HistoryTimeframe.all => null,
  };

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

  return ref.watch(ledgerRepositoryProvider).watchTransactions(
        from: from,
        types: types,
        limit: 500,
      );
});

int? _monthsBackFor(AnalyticsTimeframe tf) => switch (tf) {
      AnalyticsTimeframe.sixMonths => 6,
      AnalyticsTimeframe.oneYear => 12,
      AnalyticsTimeframe.all => null,
    };

final segregatedDailyAnalyticsProvider =
    Provider<AsyncValue<DailyAnalyticsSummary>>((ref) {
  final monthsBack = _monthsBackFor(ref.watch(analyticsTimeframeProvider));
  return ref.watch(dailyAnalyticsFamily(monthsBack));
});

final segregatedInvestmentAnalyticsProvider =
    Provider<AsyncValue<InvestmentAnalyticsSummary>>((ref) {
  final monthsBack = _monthsBackFor(ref.watch(analyticsTimeframeProvider));
  return ref.watch(investmentAnalyticsFamily(monthsBack));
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
