import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/daily_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/investment_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_deletion.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late InvestmentRepositoryImpl investmentRepo;
  late LedgerRepositoryImpl ledgerRepo;
  late DailyAnalyticsRepositoryImpl dailyAnalyticsRepo;
  late InvestmentAnalyticsRepositoryImpl invAnalyticsRepo;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    final ids = UuidV4Generator();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    investmentRepo = InvestmentRepositoryImpl(db.investmentDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
    dailyAnalyticsRepo = DailyAnalyticsRepositoryImpl(db.segregatedAnalyticsDao);
    invAnalyticsRepo =
        InvestmentAnalyticsRepositoryImpl(db.segregatedAnalyticsDao);
  });

  tearDown(() async {
    await db.close();
  });

  test(
      'nullable-category inflow, negative daily outflow allowed, transfer & buy guards enforced, carry-over accurate',
      () async {
    final nowUtc = DateTime.now().toUtc();
    final currentMonth = DateTime.utc(nowUtc.year, nowUtc.month, 1);
    final prevMonth = DateTime.utc(nowUtc.year, nowUtc.month - 1, 10);

    final bca = (await accountRepo.createAccount(
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final rdn = (await accountRepo.createAccount(
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;

    final food = (await categoryRepo.createCategory(
      name: 'Food',
      rootCategoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 2000000,
    ))
        .valueOrNull!;
    final coffee = (await categoryRepo.createCategory(
      parentId: food.id,
      name: 'Coffee',
    ))
        .valueOrNull!;
    final idxPortfolio = (await categoryRepo.createCategory(
      name: 'IDX Stocks',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;
    final bbca = (await investmentRepo.createAsset(
      ticker: 'BBCA',
      name: 'Bank Central Asia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      initialPrice: Decimal.fromInt(10000),
    ))
        .valueOrNull!;

    // 1. Account-only Inflow in prevMonth (+10M into BCA, categoryId IS NULL)
    final dep = await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: bca.id,
        amountMinor: 10000000,
        occurredAt: prevMonth,
        description: 'Last month salary',
      ),
    );
    expect(dep.isSuccess, isTrue);
    expect(dep.valueOrNull!.entries.single.categoryId, isNull);

    // 2. Spend 3M in prevMonth
    final prevExp = await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: coffee.id, amountMinor: 3000000)],
        occurredAt: prevMonth,
        description: 'Coffee beans bulk',
      ),
    );
    expect(prevExp.isSuccess, isTrue);

    // 3. Neutral Transfer exceeding 7M fails
    final overTransfer = await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: bca.id,
        toAccountId: rdn.id,
        fromAmountMinor: 8000000,
        toAmountMinor: 8000000,
        occurredAt: prevMonth,
      ),
    );
    expect(overTransfer.failureOrNull, isA<InsufficientFundsFailure>());

    // Valid transfer 2M (BCA -> Stockbit RDN) -> Daily ends prevMonth at 5M
    final validTransfer = await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: bca.id,
        toAccountId: rdn.id,
        fromAmountMinor: 2000000,
        toAmountMinor: 2000000,
        occurredAt: prevMonth,
        description: 'Fund RDN',
      ),
    );
    expect(validTransfer.isSuccess, isTrue);

    // 4. Current month Daily expense (-6M) allowed even though 5M - 6M = -1M (A2)
    final curExp = await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: coffee.id, amountMinor: 6000000)],
        occurredAt: currentMonth,
        description: 'Large daily expense',
      ),
    );
    expect(curExp.isSuccess, isTrue);

    // Verify monthly carry-over for currentMonth:
    // carriedOver = +5M, monthlyInflow = 0, monthlyOutflow = 6M, available = -1M
    final curPeriod = await ledgerRepo
        .watchDailyCashFlowSummary(
          monthStart: currentMonth,
          baseCurrency: 'IDR',
        )
        .first;
    expect(curPeriod.carriedOverMinor, 5000000);
    expect(curPeriod.monthlyInflowMinor, 0);
    expect(curPeriod.monthlyOutflowMinor, 6000000);
    expect(curPeriod.netMonthlyCashFlowMinor, -6000000);
    expect(curPeriod.availableDailyCashMinor, -1000000);

    // 5. Asset Buy checks account-level Buying Power (2M on Stockbit RDN)
    final buyOver = await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: idxPortfolio.id,
        assetId: bbca.id,
        units: Decimal.fromInt(250),
        unitPrice: Decimal.fromInt(10000),
        occurredAt: currentMonth,
      ),
    );
    expect(buyOver.failureOrNull, isA<InsufficientFundsFailure>());

    final buyOk = await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: idxPortfolio.id,
        assetId: bbca.id,
        units: Decimal.fromInt(150),
        unitPrice: Decimal.fromInt(10000),
        occurredAt: currentMonth,
      ),
    );
    expect(buyOk.isSuccess, isTrue);
    expect((await ledgerRepo.getAccountCashBalanceMinor(rdn.id)).valueOrNull, 500000);

    // Aggregated folder ledger on parent Food shows Coffee entry tagged isDescendant = true
    final folderLedger =
        await categoryRepo.watchAggregatedFolderLedger(food.id).first;
    expect(folderLedger.length, 2);
    expect(folderLedger.every((e) => e.isDescendant && e.categoryName == 'Coffee'), isTrue);

    // watchTransactions(categoryId: food.id) matches subtree both full & month-scoped.
    final allFoodTxs =
        await ledgerRepo.watchTransactions(categoryId: food.id).first;
    expect(allFoodTxs.length, 2);
    final nextMonth = DateTime.utc(currentMonth.year, currentMonth.month + 1, 1);
    final curMonthFoodTxs = await ledgerRepo
        .watchTransactions(
          categoryId: food.id,
          from: currentMonth,
          to: nextMonth,
        )
        .first;
    expect(curMonthFoodTxs.length, 1);
    expect(curMonthFoodTxs.single.description, 'Large daily expense');

    // Segregated analytics isolation:
    // 10M deposit inflow; 3M (prevExp) + 6M (curExp) + 2M (BCA -> RDN cross-workspace) = 11M outflow;
    // expenseBreakdown strictly reflects spending categories (6M).
    final dailyAna = await dailyAnalyticsRepo
        .watchDailyAnalytics(monthsBack: 6, baseCurrency: 'IDR')
        .first;
    expect(dailyAna.totalInflowMinor, 10000000);
    expect(dailyAna.totalOutflowMinor, 11000000);
    expect(dailyAna.liquidDailyCashMinor, -1000000);
    expect(dailyAna.expenseBreakdown.single.amountMinor, 6000000);

    final invAna = await invAnalyticsRepo
        .watchInvestmentAnalytics(monthsBack: 6, baseCurrency: 'IDR')
        .first;
    expect(invAna.totalNetFundedMinor, 2000000);
    expect(invAna.totalBuyingPowerMinor, 500000);
    expect(invAna.totalCostBasisMinor, 1500000);
    expect(invAna.totalMarketValueMinor, 2000000);
    expect(invAna.assetPlItems.single.ticker, 'BBCA');
  });

  test('edit & delete transaction recalculate cost basis atomically', () async {
    final t1 = DateTime.utc(2026, 12, 1);
    final t2 = DateTime.utc(2026, 12, 2);
    final t3 = DateTime.utc(2026, 12, 3);

    final rdn = (await accountRepo.createAccount(
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final cat = (await categoryRepo.createCategory(
      name: 'IDX Stocks',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;
    final bbca = (await investmentRepo.createAsset(
      ticker: 'BBCA',
      name: 'BCA',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.manual,
    ))
        .valueOrNull!;

    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: rdn.id,
        amountMinor: 5000000,
        occurredAt: t1,
      ),
    );

    final buy1 = (await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: cat.id,
        assetId: bbca.id,
        units: Decimal.fromInt(100),
        unitPrice: Decimal.fromInt(8000),
        occurredAt: t1,
      ),
    ))
        .valueOrNull!;

    final buy2 = (await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: cat.id,
        assetId: bbca.id,
        units: Decimal.fromInt(100),
        unitPrice: Decimal.fromInt(10000),
        occurredAt: t2,
      ),
    ))
        .valueOrNull!;

    // Sell 150 @ 11,000 = 1,650,000 proceeds. Average basis = (800k + 1M) * 150/200 = 1,350,000 -> realized +300k
    final sell = (await ledgerRepo.recordAssetSell(
      RecordAssetSellCommand(
        accountId: rdn.id,
        categoryId: cat.id,
        assetId: bbca.id,
        units: Decimal.fromInt(150),
        unitPrice: Decimal.fromInt(11000),
        occurredAt: t3,
      ),
    ))
        .valueOrNull!;

    // Deleting buy1 fails because 100 < 150 subsequent sell
    final failDel = await ledgerRepo.deleteTransaction(buy1.id);
    expect(failDel.failureOrNull, isA<InsufficientHoldingsFailure>());

    // Edit buy2 from 100 -> 150 @ 10,000 (cash check: 5M - 800k = 4.2M >= 1.5M ok)
    // New total basis = 800k + 1.5M = 2.3M over 250 units = 9,200/unit.
    // Sell 150 @ 11,000 -> soldBasis = 1,380,000 -> realized = 1,650,000 - 1,380,000 = +270,000
    // Remaining = 100 units @ 920,000 basis.
    final editBuy2 = await ledgerRepo.updateTransaction(
      UpdateAssetBuyCommand(
        transactionId: buy2.id,
        accountId: rdn.id,
        categoryId: cat.id,
        assetId: bbca.id,
        units: Decimal.fromInt(150),
        unitPrice: Decimal.fromInt(10000),
        occurredAt: t2,
      ),
    );
    expect(editBuy2.isSuccess, isTrue);

    final posAfterEdit = (await investmentRepo.getPosition(
      accountId: rdn.id,
      categoryId: cat.id,
      assetId: bbca.id,
    ))
        .valueOrNull!;
    expect(posAfterEdit.unitsHeld, Decimal.fromInt(100));
    expect(posAfterEdit.totalCostBasisMinor, 920000);
    expect(posAfterEdit.realizedPlMinor, 270000);

    // Deleting sell restores 250 units & resets realizedPlMinor to 0
    final delSell = await ledgerRepo.deleteTransaction(sell.id);
    expect(delSell.isSuccess, isTrue);
    final posAfterDel = (await investmentRepo.getPosition(
      accountId: rdn.id,
      categoryId: cat.id,
      assetId: bbca.id,
    ))
        .valueOrNull!;
    expect(posAfterDel.unitsHeld, Decimal.fromInt(250));
    expect(posAfterDel.totalCostBasisMinor, 2300000);
    expect(posAfterDel.realizedPlMinor, 0);
  });

  test('safe category deletion reassigns children and entries atomically',
      () async {
    final now = DateTime.now().toUtc();
    final bca = (await accountRepo.createAccount(
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final food = (await categoryRepo.createCategory(
      name: 'Food',
      rootCategoryType: CategoryType.expense,
    ))
        .valueOrNull!;
    final dining = (await categoryRepo.createCategory(
      parentId: food.id,
      name: 'Dining',
    ))
        .valueOrNull!;
    final coffee = (await categoryRepo.createCategory(
      parentId: dining.id,
      name: 'Coffee',
    ))
        .valueOrNull!;

    await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: dining.id, amountMinor: 50000)],
        occurredAt: now,
      ),
    );

    final impact = (await categoryRepo.getDeletionImpact(dining.id)).valueOrNull!;
    expect(impact.requiresSafeHandling, isTrue);
    expect(impact.directChildCount, 1);
    expect(impact.directLedgerEntryCount, 1);

    // Silent delete rejected
    final silent = await categoryRepo.safeDeleteCategory(categoryId: dining.id);
    expect(silent.failureOrNull, isA<ValidationFailure>());

    // Reassign to parent Food
    final delToParent = await categoryRepo.safeDeleteCategory(
      categoryId: dining.id,
      target: SafeDeleteTarget.toParent,
    );
    expect(delToParent.isSuccess, isTrue);

    final movedChild = (await categoryRepo.getById(coffee.id)).valueOrNull!;
    expect(movedChild.parentId, food.id);
    expect(movedChild.depth, 1);

    // Deleting Food moves its direct ledger entry to Uncategorized (category_id IS NULL)
    final delFood = await categoryRepo.safeDeleteCategory(
      categoryId: food.id,
      target: SafeDeleteTarget.toUncategorized,
    );
    expect(delFood.isSuccess, isTrue);
    final txs = await ledgerRepo.watchRecentTransactions().first;
    expect(txs.single.entries.single.categoryId, isNull);
  });

  test(
      'buy fees are included in Invested (cost basis) while Market Value excludes fee (-5k P/L), and subsequent buys sync latest trade price',
      () async {
    final t1 = DateTime.now().toUtc();
    final t2 = t1.add(const Duration(seconds: 2));

    final rdn = (await accountRepo.createAccount(
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final idxCat = (await categoryRepo.createCategory(
      name: 'IDX Stocks',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;

    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: rdn.id,
        amountMinor: 200000,
        occurredAt: t1,
      ),
    );

    // Asset A: Buy 20k gross + 5k fee (total cash paid = 25k) ->
    // Invested = 25k, Market = 20k, Unrealized P/L = -5,000!
    final taxedAsset = (await investmentRepo.createAsset(
      ticker: 'AADI',
      name: 'Adaro Minerals',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(2000),
    ))
        .valueOrNull!;

    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: idxCat.id,
        assetId: taxedAsset.id,
        units: Decimal.fromInt(10),
        unitPrice: Decimal.fromInt(2000),
        feeMinor: 5000,
        occurredAt: t1,
      ),
    );

    final rollupAfterTaxed = await categoryRepo
        .watchCategoryRollup(idxCat.id, baseCurrency: 'IDR')
        .first;
    final holdingsAfterTaxed = await investmentRepo
        .watchHoldingsInCategorySubtree(idxCat.id, baseCurrency: 'IDR')
        .first;
    final accAfterTaxed = (await accountRepo.watchAccountsWithBalances().first)
        .firstWhere((a) => a.account.id == rdn.id);

    expect(rollupAfterTaxed.totalInvestedMinor, 25000);
    expect(rollupAfterTaxed.currentPortfolioValueMinor, 20000);
    expect(rollupAfterTaxed.unrealizedPlMinor, -5000);
    expect(holdingsAfterTaxed.single.investedPrincipalMinor, 25000);
    expect(holdingsAfterTaxed.single.unrealizedPlMinor, -5000);
    expect(accAfterTaxed.investedCostBasisMinor, 25000);

    // Asset B: Buy 50k @ 5,000, then Buy 20k @ higher price (1 unit @ 20,000):
    // lastPrice automatically updates to 20,000 instead of staying at 5,000!
    final growthAsset = (await investmentRepo.createAsset(
      ticker: 'GROW',
      name: 'Growth Corp',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(5000),
    ))
        .valueOrNull!;

    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: idxCat.id,
        assetId: growthAsset.id,
        units: Decimal.fromInt(10),
        unitPrice: Decimal.fromInt(5000),
        occurredAt: t1,
      ),
    );
    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: idxCat.id,
        assetId: growthAsset.id,
        units: Decimal.fromInt(1),
        unitPrice: Decimal.fromInt(20000),
        occurredAt: t2,
      ),
    );

    final updatedAsset =
        (await investmentRepo.getAssetById(growthAsset.id)).valueOrNull!;
    expect(updatedAsset.lastPrice, Decimal.fromInt(20000));

    final holdingsAfterBoth = await investmentRepo
        .watchHoldingsInCategorySubtree(idxCat.id, baseCurrency: 'IDR')
        .first;
    final growthHolding =
        holdingsAfterBoth.firstWhere((h) => h.asset.id == growthAsset.id);
    expect(growthHolding.investedPrincipalMinor, 70000);
    expect(growthHolding.currentMarketValueMinor, 220000);
    expect(growthHolding.unrealizedPlMinor, 150000);
  });
}
