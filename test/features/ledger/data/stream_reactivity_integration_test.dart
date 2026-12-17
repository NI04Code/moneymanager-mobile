import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/daily_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/recurring/data/repositories/recurring_repository_impl.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late LedgerRepositoryImpl ledgerRepo;
  late DailyAnalyticsRepositoryImpl dailyAnalyticsRepo;
  late RecurringRepositoryImpl recurringRepo;

  setUp(() {
    db = AppDatabase(openInMemoryConnection());
    final ids = UuidV4Generator();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
    dailyAnalyticsRepo = DailyAnalyticsRepositoryImpl(db.segregatedAnalyticsDao);
    recurringRepo = RecurringRepositoryImpl(db.recurringDao, ids);
  });

  tearDown(() async {
    await db.close();
  });

  test(
      'creating folder and adding/editing/deleting records reactively update all subscribed UI streams concurrently',
      () async {
    final nowLocal = DateTime.now();
    final monthStart = DateTime.utc(nowLocal.year, nowLocal.month, 1);
    final bca = (await accountRepo.createAccount(
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;

    // 1. Start recurring watcher FIRST (previously hijacked Drift's SELECT 1 StreamKey!).
    final recurringSub = recurringRepo.watchWorkflows().listen((_) {});
    addTearDown(recurringSub.cancel);

    final latestRollups = <List<CategoryRollup>>[];
    final latestDailyHero = <DailyCashFlowSummary>[];
    final latestHistory = <List<LedgerTransaction>>[];
    final latestAnalytics = <DailyAnalyticsSummary>[];

    final subRollups = categoryRepo
        .watchRootCategoryRollups(baseCurrency: 'IDR')
        .listen(latestRollups.add);
    final subHero = ledgerRepo
        .watchDailyCashFlowSummary(
          monthStart: monthStart,
          baseCurrency: 'IDR',
        )
        .listen(latestDailyHero.add);
    final subHistory =
        ledgerRepo.watchTransactions(limit: 50).listen(latestHistory.add);
    final subAnalytics = dailyAnalyticsRepo
        .watchDailyAnalytics(monthsBack: 6, baseCurrency: 'IDR')
        .listen(latestAnalytics.add);

    addTearDown(() async {
      await Future.wait([
        subRollups.cancel(),
        subHero.cancel(),
        subHistory.cancel(),
        subAnalytics.cancel(),
      ]);
    });

    Future<void> waitUntil(bool Function() condition) async {
      final deadline = DateTime.now().add(const Duration(seconds: 3));
      while (!condition()) {
        if (DateTime.now().isAfter(deadline)) {
          fail('Timed out waiting for reactive stream emission');
        }
        await Future<void>.delayed(const Duration(milliseconds: 15));
      }
    }

    // Wait for initial emissions.
    await waitUntil(
      () =>
          latestRollups.isNotEmpty &&
          latestDailyHero.isNotEmpty &&
          latestHistory.isNotEmpty &&
          latestAnalytics.isNotEmpty,
    );

    // 2. Create folder -> watchRootCategoryRollups emits immediately without manual refresh.
    final food = (await categoryRepo.createCategory(
      name: 'Food & Dining',
      rootCategoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 3000000,
    ))
        .valueOrNull!;
    await waitUntil(
      () => latestRollups.last.any((r) => r.category.id == food.id),
    );

    // 3. Add deposit (+5,000,000) -> main card & history emit immediately.
    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: bca.id,
        amountMinor: 5000000,
        occurredAt: DateTime.now().toUtc(),
        description: 'Salary',
      ),
    );
    await waitUntil(
      () =>
          latestDailyHero.last.availableDailyCashMinor == 5000000 &&
          latestDailyHero.last.monthlyInflowMinor == 5000000 &&
          latestHistory.last.length == 1 &&
          latestAnalytics.last.totalInflowMinor == 5000000,
    );

    // 4. Add expense (-1,200,000) -> hero, rollups, history, analytics all update immediately.
    final withdrawal = (await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: food.id, amountMinor: 1200000)],
        occurredAt: DateTime.now().toUtc(),
        description: 'Lunch',
      ),
    ))
        .valueOrNull!;
    await waitUntil(
      () =>
          latestDailyHero.last.availableDailyCashMinor == 3800000 &&
          latestDailyHero.last.monthlyOutflowMinor == 1200000 &&
          latestRollups.last.single.spentThisMonthMinor == 1200000 &&
          latestHistory.last.length == 2 &&
          latestAnalytics.last.totalOutflowMinor == 1200000,
    );

    // 5. Edit record (-1,200,000 -> -2,000,000) -> all views reflect updated amount.
    await ledgerRepo.updateTransaction(
      UpdateWithdrawalCommand(
        transactionId: withdrawal.id,
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: food.id, amountMinor: 2000000)],
        occurredAt: withdrawal.occurredAt,
        description: 'Lunch updated',
      ),
    );
    await waitUntil(
      () =>
          latestDailyHero.last.availableDailyCashMinor == 3000000 &&
          latestDailyHero.last.monthlyOutflowMinor == 2000000 &&
          latestRollups.last.single.spentThisMonthMinor == 2000000 &&
          latestHistory.last.first.description == 'Lunch updated' &&
          latestAnalytics.last.totalOutflowMinor == 2000000,
    );

    // 6. Delete record -> all views revert cleanly without manual refresh.
    await ledgerRepo.deleteTransaction(withdrawal.id);
    await waitUntil(
      () =>
          latestDailyHero.last.availableDailyCashMinor == 5000000 &&
          latestDailyHero.last.monthlyOutflowMinor == 0 &&
          latestRollups.last.single.spentThisMonthMinor == 0 &&
          latestHistory.last.length == 1 &&
          latestAnalytics.last.totalOutflowMinor == 0,
    );
  });
}
