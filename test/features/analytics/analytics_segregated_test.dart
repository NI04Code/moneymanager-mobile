import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/daily_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/investment_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_panels.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/market_sync/data/repositories/market_cache_repository_impl.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late InvestmentRepositoryImpl investmentRepo;
  late LedgerRepositoryImpl ledgerRepo;
  late MarketCacheRepositoryImpl marketCacheRepo;
  late DailyAnalyticsRepositoryImpl dailyAnalyticsRepo;
  late InvestmentAnalyticsRepositoryImpl invAnalyticsRepo;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    final ids = UuidV4Generator();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    investmentRepo = InvestmentRepositoryImpl(db.investmentDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
    marketCacheRepo = MarketCacheRepositoryImpl(db.marketCacheDao);
    dailyAnalyticsRepo = DailyAnalyticsRepositoryImpl(db.segregatedAnalyticsDao);
    invAnalyticsRepo =
        InvestmentAnalyticsRepositoryImpl(db.segregatedAnalyticsDao);
  });

  tearDown(() async {
    await db.close();
  });

  test(
      'DailyAnalyticsRepositoryImpl computes savings rate, burn, leaf categories, weekdays, and inv transfers',
      () async {
    final nowLocal = DateTime.now();
    final todayNoon = DateTime(nowLocal.year, nowLocal.month, nowLocal.day, 12);
    final yesterdayNoon = todayNoon.subtract(const Duration(days: 1));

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
      monthlyBudgetCapMinor: 3000000,
    ))
        .valueOrNull!;
    final grab = (await categoryRepo.createCategory(
      parentId: food.id,
      name: 'Grab',
    ))
        .valueOrNull!;
    final transport = (await categoryRepo.createCategory(
      name: 'Transport',
      rootCategoryType: CategoryType.expense,
    ))
        .valueOrNull!;

    expect(
      (await ledgerRepo.recordDeposit(
        RecordDepositCommand(
          accountId: bca.id,
          amountMinor: 10000000,
          occurredAt: yesterdayNoon.toUtc(),
          description: 'Salary',
        ),
      ))
          .isSuccess,
      isTrue,
    );
    expect(
      (await ledgerRepo.recordWithdrawal(
        RecordWithdrawalCommand(
          accountId: bca.id,
          lines: [
            CategorySplitAllocation(categoryId: grab.id, amountMinor: 1500000),
            CategorySplitAllocation(
              categoryId: transport.id,
              amountMinor: 500000,
            ),
          ],
          occurredAt: todayNoon.toUtc(),
          description: 'Food & ride',
        ),
      ))
          .isSuccess,
      isTrue,
    );
    expect(
      (await ledgerRepo.recordAccountTransfer(
        RecordAccountTransferCommand(
          fromAccountId: bca.id,
          toAccountId: rdn.id,
          fromAmountMinor: 2000000,
          toAmountMinor: 2000000,
          occurredAt: todayNoon.toUtc(),
          description: 'Top up RDN',
        ),
      ))
          .isSuccess,
      isTrue,
    );

    final summary = await dailyAnalyticsRepo
        .watchDailyAnalytics(
          monthsBack: null,
          daysBack: 7,
          baseCurrency: 'IDR',
        )
        .first;

    expect(summary.totalInflowMinor, 10000000);
    expect(summary.totalOutflowMinor, 4000000);
    expect(summary.netCashFlowMinor, 6000000);
    expect(summary.liquidDailyCashMinor, 6000000);
    expect(summary.fundedToInvestmentMinor, 2000000);
    expect(summary.returnedFromInvestmentMinor, 0);
    expect(summary.windowDays, 7);
    expect(summary.savingsRatePercent, Decimal.fromInt(60));
    expect(summary.avgDailyBurnMinor, 571429); // 4,000,000 / 7 half-up

    expect(summary.periodTopCategories.length, 2);
    expect(summary.periodTopCategories.first.name, 'Food / Grab');
    expect(summary.periodTopCategories.first.amountMinor, 1500000);
    expect(summary.periodTopCategories[1].name, 'Transport');
    expect(summary.periodTopCategories[1].amountMinor, 500000);

    // Transfers excluded from weekday spending habit; withdrawal weekday equals todayNoon.weekday.
    expect(summary.weekdaySpend.length, 7);
    final spendTodayWd =
        summary.weekdaySpend.firstWhere((w) => w.weekday == todayNoon.weekday);
    expect(spendTodayWd.amountMinor, 2000000);
    expect(summary.weekdaySpend.fold<int>(0, (s, w) => s + w.amountMinor), 2000000);
  });

  test(
      'InvestmentAnalyticsRepositoryImpl tracks fees, income series, and account/currency/class exposures',
      () async {
    final nowUtc = DateTime.now().toUtc();

    await marketCacheRepo.saveFxRates(
      baseCurrency: 'USD',
      rates: {'IDR': Decimal.fromInt(16000)},
      source: FxRateSource.manual,
    );

    final rdn = (await accountRepo.createAccount(
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final ibkr = (await accountRepo.createAccount(
      name: 'IBKR USD',
      accountType: AccountType.investment,
      currency: 'USD',
    ))
        .valueOrNull!;

    final idxStocks = (await categoryRepo.createCategory(
      name: 'IDX Stocks',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;
    final usEtf = (await categoryRepo.createCategory(
      name: 'US ETFs',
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
    final voo = (await investmentRepo.createAsset(
      ticker: 'VOO',
      name: 'Vanguard S&P 500',
      assetClass: AssetClass.etf,
      currency: 'USD',
      priceSource: PriceSource.manual,
      initialPrice: Decimal.fromInt(500),
    ))
        .valueOrNull!;

    // Fund accounts
    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: rdn.id,
        amountMinor: 5000000,
        occurredAt: nowUtc,
      ),
    );
    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: ibkr.id,
        amountMinor: 100000, // $1,000.00 = Rp 16,000,000
        occurredAt: nowUtc,
      ),
    );

    // Buy 200 BBCA @ 10,000 (2,000,000 + 10,000 fee = 2,010,000 cost basis)
    expect(
      (await ledgerRepo.recordAssetBuy(
        RecordAssetBuyCommand(
          accountId: rdn.id,
          categoryId: idxStocks.id,
          assetId: bbca.id,
          units: Decimal.fromInt(200),
          unitPrice: Decimal.fromInt(10000),
          feeMinor: 10000,
          occurredAt: nowUtc,
        ),
      ))
          .isSuccess,
      isTrue,
    );

    // Sell 100 BBCA @ 12,000 with 5,000 fee -> gross 1,200,000, net 1,195,000,
    // sold cost basis 1,005,000, realized P/L = +190,000.
    expect(
      (await ledgerRepo.recordAssetSell(
        RecordAssetSellCommand(
          accountId: rdn.id,
          categoryId: idxStocks.id,
          assetId: bbca.id,
          units: Decimal.fromInt(100),
          unitPrice: Decimal.fromInt(12000),
          feeMinor: 5000,
          occurredAt: nowUtc,
        ),
      ))
          .isSuccess,
      isTrue,
    );

    // Dividend on BBCA: gross 60,000 - 6,000 tax = 54,000 net dividend.
    expect(
      (await ledgerRepo.recordDividend(
        RecordDividendCommand(
          accountId: rdn.id,
          categoryId: idxStocks.id,
          assetId: bbca.id,
          grossAmountMinor: 60000,
          feeMinor: 6000,
          occurredAt: nowUtc,
        ),
      ))
          .isSuccess,
      isTrue,
    );

    // Buy 1 VOO @ $500 ($500.00 + $1.00 fee -> 50,100 USD cents = Rp 8,016,000)
    expect(
      (await ledgerRepo.recordAssetBuy(
        RecordAssetBuyCommand(
          accountId: ibkr.id,
          categoryId: usEtf.id,
          assetId: voo.id,
          units: Decimal.one,
          unitPrice: Decimal.fromInt(500),
          feeMinor: 100,
          occurredAt: nowUtc,
        ),
      ))
          .isSuccess,
      isTrue,
    );

    final summary = await invAnalyticsRepo
        .watchInvestmentAnalytics(
          monthsBack: 6,
          daysBack: null,
          baseCurrency: 'IDR',
        )
        .first;

    // Total fees paid: 10,000 + 5,000 + 6,000 + (100 cents * 16,000 = 16,000) = 37,000 IDR.
    expect(summary.totalFeesPaidMinor, 37000);
    expect(summary.windowFeesPaidMinor, 37000);
    expect(summary.realizedPlMinor, 190000);
    expect(summary.windowRealizedPlMinor, 190000);
    expect(summary.totalDividendsMinor, 54000);
    expect(summary.windowDividendsMinor, 54000);

    // Remaining holdings market value:
    // 100 BBCA @ lastPrice 12,000 (updated on sell) = 1,200,000 IDR
    // 1 VOO @ $500 * 16,000 = 8,000,000 IDR -> total holdings = 9,200,000 IDR
    expect(summary.assetsMarketValueMinor, 9200000);

    expect(
      summary.accountAllocation.map((a) => '${a.name}:${a.amountMinor}'),
      containsAll(['IBKR USD:8000000', 'Stockbit RDN:1200000']),
    );
    expect(
      summary.currencyAllocation.map((a) => '${a.name}:${a.amountMinor}'),
      containsAll(['USD:8000000', 'IDR:1200000']),
    );
    expect(
      summary.assetClassAllocation.map((a) => '${a.name}:${a.amountMinor}'),
      containsAll(['ETFs:8000000', 'Stocks:1200000']),
    );
    expect(summary.incomeSeries.last.dividendsMinor, 54000);
    expect(summary.incomeSeries.last.realizedPlMinor, 190000);

    // Reclassifying BBCA from Stock to Deposito updates assetClassAllocation live.
    expect(
      (await investmentRepo.updateAsset(
        assetId: bbca.id,
        ticker: bbca.ticker,
        name: bbca.name,
        assetClass: AssetClass.deposito,
        interestRateBps: 450,
      ))
          .isSuccess,
      isTrue,
    );
    final updatedSummary = await invAnalyticsRepo
        .watchInvestmentAnalytics(
          monthsBack: 6,
          daysBack: null,
          baseCurrency: 'IDR',
        )
        .first;
    expect(
      updatedSummary.assetClassAllocation
          .map((a) => '${a.name}:${a.amountMinor}'),
      containsAll(['ETFs:8000000', 'Deposito:1200000']),
    );
    expect(
      updatedSummary.assetClassAllocation.any((a) => a.name == 'Stocks'),
      isFalse,
    );
  });

  testWidgets(
      'DailyAnalyticsPanel and InvestmentAnalyticsPanel render new cards and exposure toggles',
      (tester) async {
    final now = DateTime.utc(2026, 12, 10);
    final dailySummary = DailyAnalyticsSummary(
      baseCurrency: 'IDR',
      totalInflowMinor: 10000000,
      totalOutflowMinor: 4000000,
      liquidDailyCashMinor: 6000000,
      windowDays: 7,
      fundedToInvestmentMinor: 1500000,
      returnedFromInvestmentMinor: 0,
      monthlySeries: [
        MonthlyCashFlowBar(
          monthStart: now,
          inflowMinor: 10000000,
          outflowMinor: 4000000,
        ),
      ],
      expenseBreakdown: [
        AllocationBreakdownItem(
          id: 'cat-food',
          name: 'Food',
          amountMinor: 2500000,
          sharePercent: Decimal.fromInt(100),
          budgetCapMinor: 3000000,
        ),
      ],
      periodTopCategories: [
        AllocationBreakdownItem(
          id: 'cat-grab',
          name: 'Food / Grab',
          amountMinor: 1800000,
          sharePercent: Decimal.fromInt(72),
        ),
      ],
      weekdaySpend: [
        WeekdaySpendItem(
          weekday: 6,
          amountMinor: 1800000,
          sharePercent: Decimal.fromInt(100),
          txCount: 3,
        ),
        for (var d in [1, 2, 3, 4, 5, 7])
          WeekdaySpendItem(
            weekday: d,
            amountMinor: 0,
            sharePercent: Decimal.zero,
            txCount: 0,
          ),
      ],
      cashTrendSeries: [
        LiquidCashPoint(monthStart: now, balanceMinor: 6000000),
      ],
    );

    final invSummary = InvestmentAnalyticsSummary(
      baseCurrency: 'IDR',
      totalMarketValueMinor: 12000000,
      totalNetFundedMinor: 10000000,
      totalBuyingPowerMinor: 2000000,
      totalCostBasisMinor: 9000000,
      unrealizedPlMinor: 1000000,
      realizedPlMinor: 500000,
      totalDividendsMinor: 200000,
      totalFeesPaidMinor: 45000,
      windowDividendsMinor: 200000,
      windowRealizedPlMinor: 500000,
      windowFeesPaidMinor: 45000,
      performanceSeries: [
        PortfolioSeriesPoint(
          monthStart: now,
          marketValueMinor: 12000000,
          netFundedMinor: 10000000,
        ),
      ],
      portfolioAllocation: [
        AllocationBreakdownItem(
          id: 'cat-idx',
          name: 'IDX Stocks',
          amountMinor: 10000000,
          sharePercent: Decimal.fromInt(100),
        ),
      ],
      accountAllocation: [
        AllocationBreakdownItem(
          id: 'acc-rdn',
          name: 'Stockbit RDN',
          amountMinor: 10000000,
          sharePercent: Decimal.fromInt(100),
        ),
      ],
      currencyAllocation: [
        AllocationBreakdownItem(
          id: 'ccy-idr',
          name: 'IDR',
          amountMinor: 10000000,
          sharePercent: Decimal.fromInt(100),
        ),
      ],
      assetClassAllocation: [
        AllocationBreakdownItem(
          id: 'cls-stock',
          name: 'Stocks',
          amountMinor: 10000000,
          sharePercent: Decimal.fromInt(100),
        ),
      ],
      incomeSeries: [
        InvestmentIncomeBar(
          monthStart: now,
          dividendsMinor: 200000,
          realizedPlMinor: 500000,
          feesPaidMinor: 45000,
        ),
      ],
      assetPlItems: [
        AssetPlItem(
          assetId: 'asset-bbca',
          ticker: 'BBCA',
          name: 'Bank Central Asia',
          currency: 'IDR',
          marketValueMinor: 10000000,
          costBasisMinor: 9000000,
          unrealizedPlMinor: 1000000,
          realizedPlMinor: 500000,
          dividendsMinor: 200000,
          returnPercent: Decimal.parse('18.89'),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DailyAnalyticsPanel(summary: dailySummary),
                  const SizedBox(height: 24),
                  InvestmentAnalyticsPanel(summary: invSummary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cashflow & Burn Rate'), findsOneWidget);
    expect(find.text('Savings Rate'), findsOneWidget);
    expect(find.text('Daily Burn'), findsOneWidget);
    expect(find.text('Top Spending Categories'), findsOneWidget);
    expect(find.text('Food / Grab'), findsOneWidget);
    expect(find.text('Spending Rhythm (Mon–Sun)'), findsOneWidget);
    expect(find.text('Peak: Sat'), findsOneWidget);
    expect(find.text('Funded to Investments'), findsOneWidget);

    expect(find.text('Portfolio Health & Returns'), findsOneWidget);
    expect(find.text('10,000,000'), findsOneWidget);
    expect(find.text('12,000,000'), findsNothing);
    expect(find.text('+18.88%'), findsOneWidget);
    expect(find.text('+18.89%'), findsOneWidget);
    expect(find.text('Fees & Taxes'), findsOneWidget);
    expect(find.text('Portfolio Exposure'), findsOneWidget);
    expect(find.text('Dividends & Realized P/L'), findsOneWidget);
    expect(find.text('Top 1: BBCA (100%)'), findsOneWidget);

    expect(find.text('IDX Stocks'), findsOneWidget);
    await tester.ensureVisible(find.text('Account'));
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Stockbit RDN'), findsOneWidget);

    await tester.tap(find.text('Currency'));
    await tester.pumpAndSettle();
    expect(find.text('IDR'), findsOneWidget);

    await tester.tap(find.text('Class'));
    await tester.pumpAndSettle();
    expect(find.text('Stocks'), findsOneWidget);
  });
}
