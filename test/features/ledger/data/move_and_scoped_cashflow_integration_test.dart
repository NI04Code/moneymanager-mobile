import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late LedgerRepositoryImpl ledgerRepo;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    final ids = UuidV4Generator();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
  });

  tearDown(() async {
    await db.close();
  });

  test(
      'moving money from Daily Expense (BCA) to Investment (Stockbit RDN) decreases Daily Expense balance & net flow and updates per-account net flow',
      () async {
    final now = DateTime.now().toUtc();
    final monthStart = DateTime.utc(now.year, now.month, 1);
    final nextMonthStart = now.month == 12
        ? DateTime.utc(now.year + 1, 1, 1)
        : DateTime.utc(now.year, now.month + 1, 1);

    final bca = (await accountRepo.createAccount(
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final stockbit = (await accountRepo.createAccount(
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;

    final dailyExp = (await categoryRepo.createCategory(
      name: 'Daily Expense',
      rootCategoryType: CategoryType.expense,
    ))
        .valueOrNull!;
    final idxStock = (await categoryRepo.createCategory(
      name: 'IDX Stocks',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;

    // 1. Deposit 10,000,000 into (Bank BCA, Daily Expense)
    final depRes = await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: bca.id,
        splits: [
          CategorySplitAllocation(
            categoryId: dailyExp.id,
            amountMinor: 10000000,
          ),
        ],
        occurredAt: now,
        description: 'Salary',
      ),
    );
    expect(depRes.isSuccess, isTrue);

    // 2. Unified Move: 4,000,000 from (Bank BCA, Daily Expense) -> (Stockbit RDN, IDX Stocks)
    final moveRes = await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: bca.id,
        toAccountId: stockbit.id,
        categoryId: dailyExp.id,
        toCategoryId: idxStock.id,
        fromAmountMinor: 4000000,
        toAmountMinor: 4000000,
        occurredAt: now,
        description: 'Fund Stockbit IDX',
      ),
    );
    expect(moveRes.isSuccess, isTrue);

    // Verify Daily Expense bucket cash dropped from 10M to 6M, IDX Stocks is 4M
    final rollups = await categoryRepo
        .watchRootCategoryRollups(baseCurrency: 'IDR')
        .first;
    final expRollup = rollups.firstWhere((r) => r.category.id == dailyExp.id);
    final invRollup = rollups.firstWhere((r) => r.category.id == idxStock.id);
    expect(expRollup.uninvestedCashMinor, 6000000);
    expect(invRollup.uninvestedCashMinor, 4000000);

    // Verify neutral transfer NEVER counts as Monthly Inflow / Outflow
    final dailyCashFlow = await ledgerRepo
        .watchCashFlowSummary(
          from: monthStart,
          to: nextMonthStart,
          baseCurrency: 'IDR',
          nonInvestmentOnly: true,
        )
        .first;
    expect(dailyCashFlow.totalInflowMinor, 10000000);
    expect(dailyCashFlow.totalOutflowMinor, 0);
    expect(dailyCashFlow.netCashFlowMinor, 10000000);

    // Verify DailyCashFlowSummary counts Daily -> Investment transfer (4M) as Outflow,
    // leaving 6M Available Daily Cash.
    final dailyPeriod = await ledgerRepo
        .watchDailyCashFlowSummary(
          monthStart: monthStart,
          baseCurrency: 'IDR',
        )
        .first;
    expect(dailyPeriod.monthlyInflowMinor, 10000000);
    expect(dailyPeriod.monthlyOutflowMinor, 4000000);
    expect(dailyPeriod.availableDailyCashMinor, 6000000);

    // Verify per-account cash balances & Stockbit RDN buying power
    expect((await ledgerRepo.getAccountCashBalanceMinor(bca.id)).valueOrNull, 6000000);
    expect((await ledgerRepo.getAccountCashBalanceMinor(stockbit.id)).valueOrNull, 4000000);

    // Verify account-filtered rollups on Stockbit RDN show 0 in Daily Expense and 4M in IDX Stocks
    final stockbitRollups = await categoryRepo
        .watchRootCategoryRollups(baseCurrency: 'IDR', accountId: stockbit.id)
        .first;
    expect(
      stockbitRollups
          .firstWhere((r) => r.category.id == dailyExp.id)
          .uninvestedCashMinor,
      0,
    );
    expect(
      stockbitRollups
          .firstWhere((r) => r.category.id == idxStock.id)
          .uninvestedCashMinor,
      4000000,
    );

    // 3. Moving 1,500,000 back from Investment -> Daily counts as Daily Inflow.
    final returnRes = await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: stockbit.id,
        toAccountId: bca.id,
        categoryId: idxStock.id,
        toCategoryId: dailyExp.id,
        fromAmountMinor: 1500000,
        toAmountMinor: 1500000,
        occurredAt: now,
        description: 'Withdraw from RDN',
      ),
    );
    expect(returnRes.isSuccess, isTrue);

    // 4. Same-workspace Daily -> Daily transfer stays neutral (no Inflow/Outflow).
    final gopay = (await accountRepo.createAccount(
      name: 'GoPay',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: bca.id,
        toAccountId: gopay.id,
        fromAmountMinor: 500000,
        toAmountMinor: 500000,
        occurredAt: now,
        description: 'Top up GoPay',
      ),
    );

    final updatedDaily = await ledgerRepo
        .watchDailyCashFlowSummary(
          monthStart: monthStart,
          baseCurrency: 'IDR',
        )
        .first;
    expect(updatedDaily.monthlyInflowMinor, 11500000);
    expect(updatedDaily.monthlyOutflowMinor, 4000000);
    expect(updatedDaily.availableDailyCashMinor, 7500000);
  });
}
