import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_deposit_usecase.dart';

class _SequentialIdGenerator implements IdGenerator {
  int _counter = 0;

  @override
  String nextId() => 'id-${++_counter}';
}

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late InvestmentRepositoryImpl investmentRepo;
  late LedgerRepositoryImpl ledgerRepo;
  final now = DateTime.utc(2026, 12, 4);

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    final ids = _SequentialIdGenerator();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    investmentRepo = InvestmentRepositoryImpl(db.investmentDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
    await db.select(db.appSettings).get();
  });

  tearDown(() async {
    await db.close();
  });

  test(
      'recursive CTE rollups aggregate Option A holdings, cash, realized/unrealized P/L, and dividends across nested folders and multi-currency FX',
      () async {
    // 1. Accounts: BCA (IDR), Stockbit RDN (IDR), BCA Sekuritas (IDR), Moomoo Cash (USD)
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
    final bcaSek = (await accountRepo.createAccount(
      name: 'BCA Sekuritas',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final moomoo = (await accountRepo.createAccount(
      name: 'Moomoo Cash',
      accountType: AccountType.investment,
      currency: 'USD',
    ))
        .valueOrNull!;

    // 2. Cache FX rate: 1 USD = 16,000 IDR
    await db.into(db.fxRates).insert(
          FxRatesCompanion.insert(
            baseCurrency: 'USD',
            quoteCurrency: 'IDR',
            rate: Decimal.fromInt(16000),
            source: 'frankfurter',
            fetchedAt: now,
          ),
        );

    // 3. Nested Category Tree:
    // Expense (root), Savings (root), Investments (root)
    //   Investments > ID Portfolio > Blue Chips
    //   Investments > US Portfolio > Moomoo > Tech ETFs
    final catExp = (await categoryRepo.createCategory(
      name: 'Monthly Expense',
      rootCategoryType: CategoryType.expense,
    ))
        .valueOrNull!;
    final catSav = (await categoryRepo.createCategory(
      name: 'Emergency Fund',
      rootCategoryType: CategoryType.savings,
    ))
        .valueOrNull!;
    final catInvRoot = (await categoryRepo.createCategory(
      name: 'Investments',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;
    final catIdPort = (await categoryRepo.createCategory(
      parentId: catInvRoot.id,
      name: 'ID Portfolio',
    ))
        .valueOrNull!;
    final catIdBlueChips = (await categoryRepo.createCategory(
      parentId: catIdPort.id,
      name: 'Blue Chips',
    ))
        .valueOrNull!;
    final catUsPort = (await categoryRepo.createCategory(
      parentId: catInvRoot.id,
      name: 'US Portfolio',
    ))
        .valueOrNull!;
    final catUsMoomoo = (await categoryRepo.createCategory(
      parentId: catUsPort.id,
      name: 'Moomoo',
    ))
        .valueOrNull!;
    final catUsTech = (await categoryRepo.createCategory(
      parentId: catUsMoomoo.id,
      name: 'Tech ETFs',
    ))
        .valueOrNull!;

    expect(catUsTech.depth, 3);
    expect(catUsTech.categoryType, CategoryType.investment);

    // 4. Payday split deposit: Rp 10,000,000 into BCA
    final template = (await ledgerRepo.saveSplitTemplate(
      name: 'Salary Split',
      defaultAccountId: bca.id,
      items: [
        SplitTemplateItemInput(categoryId: catExp.id, allocationBps: 5000),
        SplitTemplateItemInput(categoryId: catSav.id, allocationBps: 2000),
        SplitTemplateItemInput(
          categoryId: catIdBlueChips.id,
          allocationBps: 3000,
        ),
      ],
    ))
        .valueOrNull!;

    final depositRes = await RecordDepositUseCase(ledgerRepo).executeFromTemplate(
      accountId: bca.id,
      totalAmountMinor: 10000000,
      templateId: template.id,
      occurredAt: now,
    );
    expect(depositRes.isSuccess, isTrue);

    // 5. Category Reallocation inside BCA: 500,000 from Expense -> Emergency Fund
    final reallocRes = await ledgerRepo.recordCategoryReallocation(
      RecordCategoryReallocationCommand(
        accountId: bca.id,
        fromCategoryId: catExp.id,
        toCategoryId: catSav.id,
        amountMinor: 500000,
        occurredAt: now,
      ),
    );
    expect(reallocRes.isSuccess, isTrue);

    // 6. Account Transfers inside Blue Chips:
    //    BCA -> Stockbit RDN (2,000,000)
    //    BCA -> BCA Sekuritas (1,000,000)
    await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: bca.id,
        toAccountId: stockbit.id,
        categoryId: catIdBlueChips.id,
        fromAmountMinor: 2000000,
        toAmountMinor: 2000000,
        occurredAt: now,
      ),
    );
    await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: bca.id,
        toAccountId: bcaSek.id,
        categoryId: catIdBlueChips.id,
        fromAmountMinor: 1000000,
        toAmountMinor: 1000000,
        occurredAt: now,
      ),
    );

    // 7. Deposit $200.00 (20000 cents) directly into Moomoo Cash -> Tech ETFs
    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: moomoo.id,
        splits: [
          CategorySplitAllocation(
            categoryId: catUsTech.id,
            amountMinor: 20000,
          ),
        ],
        occurredAt: now,
      ),
    );

    // 8. Assets: BBCA.JK (IDR) and QQQ (USD)
    final bbca = (await investmentRepo.createAsset(
      ticker: 'BBCA.JK',
      name: 'Bank Central Asia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(10000),
    ))
        .valueOrNull!;
    final qqq = (await investmentRepo.createAsset(
      ticker: 'QQQ',
      name: 'Invesco QQQ Trust',
      assetClass: AssetClass.etf,
      currency: 'USD',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(500),
    ))
        .valueOrNull!;

    // 9. Option A Isolation: Buy BBCA.JK in BOTH Stockbit & BCA Sekuritas!
    // Stockbit: Buy 100 @ 9,000 + fee 2,000 -> cost basis = 902,000; cash left = 1,098,000
    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: stockbit.id,
        categoryId: catIdBlueChips.id,
        assetId: bbca.id,
        units: Decimal.fromInt(100),
        unitPrice: Decimal.fromInt(9000),
        feeMinor: 2000,
        occurredAt: now,
      ),
    );
    // BCA Sekuritas: Buy 50 @ 9,500 + fee 1,000 -> cost basis = 476,000; cash left = 524,000
    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: bcaSek.id,
        categoryId: catIdBlueChips.id,
        assetId: bbca.id,
        units: Decimal.fromInt(50),
        unitPrice: Decimal.fromInt(9500),
        feeMinor: 1000,
        occurredAt: now,
      ),
    );

    // Sell 40 units of BBCA.JK in Stockbit @ 10,000 - fee 1,000:
    // Sold cost basis = 902,000 * (40 / 100) = 360,800
    // Remaining cost basis in Stockbit = 541,200 (60 units)
    // Net proceeds = 400,000 - 1,000 = 399,000; Stockbit cash = 1,098,000 + 399,000 = 1,497,000
    // Realized P/L = 399,000 - 360,800 = +38,200
    await ledgerRepo.recordAssetSell(
      RecordAssetSellCommand(
        accountId: stockbit.id,
        categoryId: catIdBlueChips.id,
        assetId: bbca.id,
        units: Decimal.fromInt(40),
        unitPrice: Decimal.fromInt(10000),
        feeMinor: 1000,
        occurredAt: now,
      ),
    );

    // Dividend in Stockbit: gross 25,000, fee 0 -> cash = 1,522,000, dividends = 25,000
    await ledgerRepo.recordDividend(
      RecordDividendCommand(
        accountId: stockbit.id,
        categoryId: catIdBlueChips.id,
        assetId: bbca.id,
        grossAmountMinor: 25000,
        occurredAt: now,
      ),
    );

    // Buy 0.25 QQQ @ $400.00 + fee $1.00 (100 cents) in Moomoo -> cost = $101.00 (10100 cents)
    // Moomoo cash left = $99.00 (9900 cents = Rp 1,584,000)
    // Current value of 0.25 QQQ @ $500.00 = $125.00 = Rp 2,000,000
    // Cost basis in IDR = $101.00 * 16,000 = Rp 1,616,000
    // Unrealized P/L in IDR = +384,000
    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: moomoo.id,
        categoryId: catUsTech.id,
        assetId: qqq.id,
        units: Decimal.parse('0.25'),
        unitPrice: Decimal.fromInt(400),
        feeMinor: 100,
        occurredAt: now,
      ),
    );

    // Verify Option A isolation: 2 separate BBCA.JK holdings in ID Blue Chips
    final idHoldings = await investmentRepo
        .watchHoldingsInCategorySubtree(catIdPort.id, baseCurrency: 'IDR')
        .first;
    expect(idHoldings.length, 2);

    // Verify Root Investments rollup via WITH RECURSIVE CTE!
    final invRollup = await categoryRepo
        .watchCategoryRollup(catInvRoot.id, baseCurrency: 'IDR')
        .first;

    // ID uninvested cash = 1,522,000 (Stockbit) + 524,000 (BCA Sek) = 2,046,000
    // US uninvested cash = $99.00 * 16,000 = 1,584,000
    // Total uninvested cash = 3,630,000
    expect(invRollup.uninvestedCashMinor, 3630000);

    // Cost basis (fee-inclusive Invested) = 541,200 (Stockbit) + 476,000 (BCA Sek) + 1,616,000 (QQQ) = 2,633,200
    expect(invRollup.totalInvestedMinor, 2633200);

    // Market value = (60 + 50) * 10,000 [1,100,000] + (0.25 * 500 * 16,000) [2,000,000] = 3,100,000
    // Unrealized P/L remains marketValue - tax-inclusive cost basis (2,633,200).
    expect(invRollup.currentPortfolioValueMinor, 3100000);
    expect(invRollup.unrealizedPlMinor, 3100000 - 2633200);
    expect(invRollup.realizedPlMinor, 38200);
    expect(invRollup.totalDividendsMinor, 25000);
    expect(invRollup.hasMissingFxRate, isFalse);

    // Verify Root rollups query returns all 3 root categories with exact totals
    final roots = await categoryRepo
        .watchRootCategoryRollups(baseCurrency: 'IDR')
        .first;
    expect(roots.length, 3);
    final expRollup = roots.firstWhere((r) => r.category.id == catExp.id);
    final savRollup = roots.firstWhere((r) => r.category.id == catSav.id);
    expect(expRollup.uninvestedCashMinor, 4500000);
    expect(savRollup.uninvestedCashMinor, 2500000);
  });

  test(
      'monthly budget cap converts via FX when baseCurrency changes instead of reinterpreting minor units',
      () async {
    final fxRes = await db.into(db.fxRates).insertOnConflictUpdate(
          FxRatesCompanion.insert(
            baseCurrency: 'USD',
            quoteCurrency: 'IDR',
            rate: Decimal.fromInt(16000),
            source: 'frankfurter',
            fetchedAt: DateTime.utc(2026, 12, 8),
          ),
        );
    expect(fxRes, greaterThanOrEqualTo(0));

    final cat = (await categoryRepo.createCategory(
      name: 'Dining',
      rootCategoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 1000000,
      budgetCapCurrency: 'IDR',
    ))
        .valueOrNull!;

    final travel = (await categoryRepo.createCategory(
      name: 'Travel',
      rootCategoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 5000, // $50.00 USD
      budgetCapCurrency: 'USD',
    ))
        .valueOrNull!;

    final idrRollup = await categoryRepo
        .watchCategoryRollup(cat.id, baseCurrency: 'IDR')
        .first;
    expect(idrRollup.effectiveMonthlyBudgetCapMinor, 1000000);

    // 1,000,000 IDR @ 16,000 IDR/USD = 62.50 USD (6250 cents, NOT 10000.00).
    final usdRollup = await categoryRepo
        .watchCategoryRollup(cat.id, baseCurrency: 'USD')
        .first;
    expect(usdRollup.effectiveMonthlyBudgetCapMinor, 6250);

    // $50.00 USD @ 16,000 IDR/USD = 800,000 IDR.
    final travelIdr = await categoryRepo
        .watchCategoryRollup(travel.id, baseCurrency: 'IDR')
        .first;
    expect(travelIdr.effectiveMonthlyBudgetCapMinor, 800000);
  });

  test(
      'root-only budget cap rules reject child caps, clear caps on demotion, and ignore legacy child caps',
      () async {
    final parent = (await categoryRepo.createCategory(
      name: 'Living',
      rootCategoryType: CategoryType.expense,
    ))
        .valueOrNull!;

    // Reject creating a child category with a monthly budget cap.
    final childCapRes = await categoryRepo.createCategory(
      parentId: parent.id,
      name: 'Rent',
      monthlyBudgetCapMinor: 1600000,
      budgetCapCurrency: 'IDR',
    );
    expect(childCapRes.isFailure, isTrue);
    expect(childCapRes.failureOrNull, isA<ValidationFailure>());

    // Create uncapped child cleanly.
    final rent = (await categoryRepo.createCategory(
      parentId: parent.id,
      name: 'Rent',
    ))
        .valueOrNull!;
    expect(rent.monthlyBudgetCapMinor, isNull);

    // Reject setting a cap on an existing child category.
    final updateChildCapRes = await categoryRepo.updateCategory(
      id: rent.id,
      monthlyBudgetCapMinor: 500000,
      budgetCapCurrency: 'IDR',
    );
    expect(updateChildCapRes.isFailure, isTrue);
    expect(updateChildCapRes.failureOrNull, isA<ValidationFailure>());

    // Create a capped root category, then demote it under Living -> cap clears.
    final dining = (await categoryRepo.createCategory(
      name: 'Dining',
      rootCategoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 1000000,
      budgetCapCurrency: 'IDR',
    ))
        .valueOrNull!;
    expect(dining.monthlyBudgetCapMinor, 1000000);

    final demoted = (await categoryRepo.updateCategory(
      id: dining.id,
      parentId: parent.id,
      updateParent: true,
    ))
        .valueOrNull!;
    expect(demoted.parentId, parent.id);
    expect(demoted.monthlyBudgetCapMinor, isNull);

    // Also test moveCategory demotion clears cap.
    final transport = (await categoryRepo.createCategory(
      name: 'Transport',
      rootCategoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 400000,
      budgetCapCurrency: 'IDR',
    ))
        .valueOrNull!;
    final moveRes = await categoryRepo.moveCategory(
      categoryId: transport.id,
      newParentId: parent.id,
    );
    expect(moveRes.isSuccess, isTrue);
    final movedRow = (await categoryRepo.getById(transport.id)).valueOrNull!;
    expect(movedRow.parentId, parent.id);
    expect(movedRow.monthlyBudgetCapMinor, isNull);

    // SQLite CHECK constraint also blocks raw child cap writes directly.
    await expectLater(
      db.categoryDao.updateCategoryById(
        rent.id,
        const CategoriesCompanion(monthlyBudgetCapMinor: Value(750000)),
      ),
      throwsException,
    );
    final parentRollup = await categoryRepo
        .watchCategoryRollup(parent.id, baseCurrency: 'IDR')
        .first;
    final rentRollup = await categoryRepo
        .watchCategoryRollup(rent.id, baseCurrency: 'IDR')
        .first;
    expect(parentRollup.effectiveMonthlyBudgetCapMinor, isNull);
    expect(rentRollup.effectiveMonthlyBudgetCapMinor, isNull);
  });

  test(
      'root expense rollups reactively sum direct and child category outflows scoped to requested monthStart',
      () async {
    final now = DateTime.now().toUtc();
    final curMonth = DateTime.utc(now.year, now.month, 1);
    final prevMonth = DateTime.utc(now.year, now.month - 1, 1);

    final bca = (await accountRepo.createAccount(
      name: 'BCA Daily',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final food = (await categoryRepo.createCategory(
      name: 'Food',
      rootCategoryType: CategoryType.expense,
    ))
        .valueOrNull!;
    final grab = (await categoryRepo.createCategory(
      parentId: food.id,
      name: 'Grab',
    ))
        .valueOrNull!;
    final gojek = (await categoryRepo.createCategory(
      parentId: food.id,
      name: 'Gojek',
    ))
        .valueOrNull!;

    // Spend directly on root category Food AND on child categories Grab & Gojek in curMonth.
    await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: food.id, amountMinor: 50000)],
        occurredAt: curMonth.add(const Duration(days: 1)),
        description: 'Direct Food',
      ),
    );
    await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: grab.id, amountMinor: 30000)],
        occurredAt: curMonth.add(const Duration(days: 2)),
        description: 'GrabFood',
      ),
    );
    await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: gojek.id, amountMinor: 20000)],
        occurredAt: curMonth.add(const Duration(days: 3)),
        description: 'GoFood',
      ),
    );
    // Record also in prevMonth.
    await ledgerRepo.recordWithdrawal(
      RecordWithdrawalCommand(
        accountId: bca.id,
        lines: [CategorySplitAllocation(categoryId: grab.id, amountMinor: 75000)],
        occurredAt: prevMonth.add(const Duration(days: 4)),
        description: 'Last month GrabFood',
      ),
    );

    final curRollups = await categoryRepo
        .watchRootCategoryRollups(baseCurrency: 'IDR', monthStart: curMonth)
        .first;
    expect(
      curRollups.firstWhere((r) => r.category.id == food.id).spentThisMonthMinor,
      100000,
    );

    final prevRollups = await categoryRepo
        .watchRootCategoryRollups(baseCurrency: 'IDR', monthStart: prevMonth)
        .first;
    expect(
      prevRollups.firstWhere((r) => r.category.id == food.id).spentThisMonthMinor,
      75000,
    );
  });

  test(
      'preserves hasOpenPositions and native P/L % when display FX rate is missing',
      () async {
    final now = DateTime.utc(2026, 12, 17);
    final usdBroker = (await accountRepo.createAccount(
      name: 'Interactive Brokers',
      accountType: AccountType.investment,
      currency: 'USD',
    ))
        .valueOrNull!;
    final usStocks = (await categoryRepo.createCategory(
      name: 'US Tech',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;
    final aapl = (await investmentRepo.createAsset(
      ticker: 'AAPL',
      name: 'Apple',
      assetClass: AssetClass.stock,
      currency: 'USD',
      priceSource: PriceSource.finnhub,
      initialPrice: Decimal.fromInt(120),
    ))
        .valueOrNull!;

    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: usdBroker.id,
        splits: [
          CategorySplitAllocation(categoryId: usStocks.id, amountMinor: 50000),
        ],
        occurredAt: now,
        description: 'Fund USD broker',
      ),
    );
    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: usdBroker.id,
        categoryId: usStocks.id,
        assetId: aapl.id,
        units: Decimal.fromInt(2),
        unitPrice: Decimal.fromInt(100),
        occurredAt: now,
        description: 'Buy 2 AAPL',
      ),
    );

    // View in IDR with NO USD/IDR FX rate in fx_rates table.
    final idrRollup = await categoryRepo
        .watchCategoryRollup(usStocks.id, baseCurrency: 'IDR')
        .first;
    expect(idrRollup.hasOpenPositions, isTrue);
    expect(idrRollup.hasMissingFxRate, isTrue);
    expect(idrRollup.totalInvestedMinor, 0);
    // Bought @ $100, current @ $120 -> +20% even while FX rate is missing.
    expect(idrRollup.unrealizedPlPercent, Decimal.fromInt(20));
  });
}
