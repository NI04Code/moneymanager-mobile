import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/daily_analytics_repository.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/investment_analytics_repository.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_ledger_item.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/repositories/category_repository.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/repositories/investment_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/home_shell.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/investment_trade_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transfer_reallocation_form_section.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/price_sync_service.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class _MockSyncService extends Mock implements PriceSyncService {}

class _MockLedgerRepository extends Mock implements LedgerRepository {}

class _MockCategoryRepository extends Mock implements CategoryRepository {}

class _MockInvestmentRepository extends Mock implements InvestmentRepository {}

class _MockDailyAnalyticsRepository extends Mock
    implements DailyAnalyticsRepository {}

class _MockInvestmentAnalyticsRepository extends Mock
    implements InvestmentAnalyticsRepository {}

class _MockMarketCacheRepository extends Mock
    implements MarketCacheRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(AssetClass.stock);
    registerFallbackValue(PriceSource.yahoo);
    registerFallbackValue(Decimal.zero);
    registerFallbackValue(FxRateSource.manual);
    registerFallbackValue(
      RecordAssetBuyCommand(
        accountId: 'a',
        categoryId: 'c',
        assetId: 'asset',
        units: Decimal.one,
        unitPrice: Decimal.one,
        occurredAt: DateTime.utc(2026),
      ),
    );
  });

  testWidgets(
      'Minimalist Ledger mobile shell renders Daily & Investments workspaces, carry-over, privacy mask, Settings, Categories, Accounts filters, segregated Analytics, and mode-adaptive Record sheet',
      (tester) async {
    final mockSync = _MockSyncService();
    final mockLedgerRepo = _MockLedgerRepository();
    final mockCategoryRepo = _MockCategoryRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final mockDailyAnalytics = _MockDailyAnalyticsRepository();
    final mockInvAnalytics = _MockInvestmentAnalyticsRepository();
    final mockMarketCache = _MockMarketCacheRepository();

    when(() => mockSync.latestSummary)
        .thenReturn(const MarketSyncSummary(state: MarketSyncState.completed));
    when(() => mockSync.statusStream).thenAnswer((_) => const Stream.empty());
    when(() => mockSync.syncIfStale(force: any(named: 'force')))
        .thenAnswer((_) async => const MarketSyncSummary(state: MarketSyncState.completed));

    final now = DateTime.utc(2026, 12, 4);
    final monthStart = DateTime.utc(now.year, now.month, 1);

    final expenseCat = Category(
      id: 'cat-food',
      name: 'Food & Dining',
      categoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 5000000,
      createdAt: now,
      updatedAt: now,
    );
    final invCat = Category(
      id: 'cat-inv',
      name: 'US Portfolio',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );

    final expenseRollup = CategoryRollup(
      category: expenseCat,
      baseCurrency: 'IDR',
      uninvestedCashMinor: 1880000,
      uninvestedCashByCurrency: const {'IDR': 1880000},
      totalInvestedMinor: 0,
      currentPortfolioValueMinor: 0,
      unrealizedPlMinor: 0,
      unrealizedPlPercent: Decimal.zero,
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
      spentThisMonthMinor: 3120000,
      effectiveMonthlyBudgetCapMinor: 5000000,
    );

    final invRollup = CategoryRollup(
      category: invCat,
      baseCurrency: 'IDR',
      uninvestedCashMinor: 1500000,
      uninvestedCashByCurrency: const {'IDR': 1500000},
      totalInvestedMinor: 2000000,
      currentPortfolioValueMinor: 2500000,
      unrealizedPlMinor: 500000,
      unrealizedPlPercent: Decimal.fromInt(25),
      realizedPlMinor: 0,
      totalDividendsMinor: 50000,
    );

    final bcaAccount = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'Bank BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 54200000,
    );
    final rdnAccount = AccountWithBalance(
      account: Account(
        id: 'acc-rdn',
        name: 'Stockbit RDN',
        accountType: AccountType.investment,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 1500000,
      investedAssetsMinor: 2500000,
      investedCostBasisMinor: 2000000,
    );

    final sampleTx = LedgerTransaction(
      id: 'tx-1',
      txType: TransactionType.withdrawal,
      occurredAt: now,
      description: 'Kopi Kenangan',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: now,
      entries: [
        LedgerEntry(
          id: 'le-1',
          transactionId: 'tx-1',
          accountId: 'acc-bca',
          categoryId: 'cat-food',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -95000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
        ),
      ],
    );

    when(
      () => mockLedgerRepo.watchCashFlowSummary(
        from: any(named: 'from'),
        to: any(named: 'to'),
        baseCurrency: any(named: 'baseCurrency'),
        accountId: any(named: 'accountId'),
        nonInvestmentOnly: any(named: 'nonInvestmentOnly'),
      ),
    ).thenAnswer(
      (_) => Stream.value(
        const CashFlowSummary(
          baseCurrency: 'IDR',
          totalInflowMinor: 32000000,
          totalOutflowMinor: 3120000,
        ),
      ),
    );

    when(
      () => mockLedgerRepo.watchDailyCashFlowSummary(
        monthStart: any(named: 'monthStart'),
        baseCurrency: any(named: 'baseCurrency'),
        accountId: null,
      ),
    ).thenAnswer(
      (_) => Stream.value(
        DailyCashFlowSummary(
          baseCurrency: 'IDR',
          monthStart: monthStart,
          carriedOverMinor: 25320000,
          monthlyInflowMinor: 32000000,
          monthlyOutflowMinor: 3120000,
          availableDailyCashMinor: 54200000,
        ),
      ),
    );

    when(
      () => mockLedgerRepo.watchDailyCashFlowSummary(
        monthStart: any(named: 'monthStart'),
        baseCurrency: any(named: 'baseCurrency'),
        accountId: 'acc-bca',
      ),
    ).thenAnswer(
      (_) => Stream.value(
        DailyCashFlowSummary(
          baseCurrency: 'IDR',
          monthStart: monthStart,
          carriedOverMinor: 45320000,
          monthlyInflowMinor: 12000000,
          monthlyOutflowMinor: 3120000,
          availableDailyCashMinor: 54200000,
        ),
      ),
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-bca'))
        .thenAnswer((_) async => const Success(54200000));
    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-rdn'))
        .thenAnswer((_) async => const Success(1500000));

    when(
      () => mockCategoryRepo.watchRootCategoryRollups(
        baseCurrency: any(named: 'baseCurrency'),
        accountId: any(named: 'accountId'),
        includeArchived: any(named: 'includeArchived'),
      ),
    ).thenAnswer((_) => Stream.value([expenseRollup, invRollup]));

    when(
      () => mockCategoryRepo.watchFrequentExpenseCategories(
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value([expenseCat]));

    when(() => mockCategoryRepo.watchAggregatedFolderLedger(any())).thenAnswer(
      (_) => Stream.value(const <CategoryLedgerItem>[]),
    );

    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value([sampleTx]));

    when(
      () => mockDailyAnalytics.watchDailyAnalytics(
        monthsBack: any(named: 'monthsBack'),
        baseCurrency: any(named: 'baseCurrency'),
      ),
    ).thenAnswer(
      (_) => Stream.value(
        DailyAnalyticsSummary(
          baseCurrency: 'IDR',
          totalInflowMinor: 32000000,
          totalOutflowMinor: 3120000,
          liquidDailyCashMinor: 54200000,
          monthlySeries: [
            MonthlyCashFlowBar(
              monthStart: DateTime.utc(2026, 12, 1),
              inflowMinor: 32000000,
              outflowMinor: 3120000,
            ),
          ],
          expenseBreakdown: [
            AllocationBreakdownItem(
              id: 'cat-food',
              name: 'Food & Dining',
              amountMinor: 3120000,
              sharePercent: Decimal.fromInt(100),
              budgetCapMinor: 5000000,
            ),
          ],
          cashTrendSeries: [
            LiquidCashPoint(
              monthStart: DateTime.utc(2026, 11, 1),
              balanceMinor: 25320000,
            ),
            LiquidCashPoint(
              monthStart: DateTime.utc(2026, 12, 1),
              balanceMinor: 54200000,
            ),
          ],
        ),
      ),
    );

    when(
      () => mockInvAnalytics.watchInvestmentAnalytics(
        monthsBack: any(named: 'monthsBack'),
        baseCurrency: any(named: 'baseCurrency'),
      ),
    ).thenAnswer(
      (_) => Stream.value(
        InvestmentAnalyticsSummary(
          baseCurrency: 'IDR',
          totalMarketValueMinor: 2500000,
          totalNetFundedMinor: 3500000,
          totalBuyingPowerMinor: 1500000,
          totalCostBasisMinor: 2000000,
          unrealizedPlMinor: 500000,
          realizedPlMinor: 0,
          totalDividendsMinor: 50000,
          performanceSeries: [
            PortfolioSeriesPoint(
              monthStart: DateTime.utc(2026, 12, 1),
              marketValueMinor: 2500000,
              netFundedMinor: 3500000,
            ),
          ],
          portfolioAllocation: [
            AllocationBreakdownItem(
              id: 'cat-inv',
              name: 'US Portfolio',
              amountMinor: 2500000,
              sharePercent: Decimal.fromInt(100),
            ),
          ],
          assetPlItems: [
            AssetPlItem(
              assetId: 'asset-nvda',
              ticker: 'NVDA',
              name: 'NVIDIA Corp',
              currency: 'IDR',
              marketValueMinor: 2500000,
              costBasisMinor: 2000000,
              unrealizedPlMinor: 500000,
              realizedPlMinor: 0,
              dividendsMinor: 50000,
              returnPercent: Decimal.fromInt(25),
            ),
          ],
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          themeModeSettingProvider.overrideWith((_) => Stream.value('system')),
          hideBalancesDefaultProvider.overrideWith((_) => Stream.value(false)),
          lastBackupAtProvider.overrideWith((_) => Stream.value('')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const <FxRate>[])),
          accountsWithBalancesProvider
              .overrideWith((_) => Stream.value([bcaAccount, rdnAccount])),
          allCategoriesProvider
              .overrideWith((_) => Stream.value([expenseCat, invCat])),
          allAssetsProvider.overrideWith((_) => Stream.value(const <Asset>[])),
          splitTemplatesProvider
              .overrideWith((_) => Stream.value(const <SplitTemplate>[])),
          rootCategoryRollupsProvider
              .overrideWith((_) => Stream.value([expenseRollup, invRollup])),
          categoryRepositoryProvider.overrideWithValue(mockCategoryRepo),
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          dailyAnalyticsRepositoryProvider.overrideWithValue(mockDailyAnalytics),
          investmentAnalyticsRepositoryProvider
              .overrideWithValue(mockInvAnalytics),
          marketCacheRepositoryProvider.overrideWithValue(mockMarketCache),
          priceSyncServiceProvider.overrideWithValue(mockSync),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1) Daily Overview renders Daily-only accounts, carry-over hero, and soft cap.
    expect(find.text('Available Daily Cash'), findsOneWidget);
    expect(find.text('IDR 54.200.000'), findsWidgets);
    expect(find.textContaining('carried over from'), findsOneWidget);
    expect(find.text('+32.000.000'), findsOneWidget);
    expect(find.text('Daily Accounts'), findsOneWidget);
    expect(find.text('Kopi Kenangan'), findsOneWidget);
    // Stockbit RDN is investment-only so it does not render as a Daily Account card.
    expect(find.text('Brokerage Accounts'), findsNothing);

    // Swipe whole Daily Overview body right -> Previous Month (Nov 2026), then left -> Current Month.
    expect(find.text('December 2026'), findsOneWidget);
    await tester.fling(
      find.text('Available Daily Cash'),
      const Offset(260, 0),
      800,
    );
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    await tester.fling(
      find.text('Available Daily Cash'),
      const Offset(-260, 0),
      800,
    );
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);

    // 2) Filtering by Bank BCA updates monthly flow & carried over total.
    await tester.tap(find.text('Bank BCA').first);
    await tester.pumpAndSettle();
    expect(find.text('+12.000.000'), findsOneWidget);
    await tester.tap(find.text('All Accounts'));
    await tester.pumpAndSettle();

    // 3) Privacy toggle inside hero card masks monetary amounts globally.
    expect(find.text('Hide'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide balances').first);
    await tester.pumpAndSettle();
    expect(find.text('••••••'), findsWidgets);
    expect(find.text('Show'), findsOneWidget);
    await tester.tap(find.byTooltip('Show balances').first);
    await tester.pumpAndSettle();

    // 4) Switch to Investments workspace.
    await tester.tap(find.text('Investments').first);
    await tester.pumpAndSettle();
    expect(find.text('Total Portfolio Value'), findsOneWidget);
    expect(find.text('Brokerage Accounts'), findsOneWidget);
    expect(find.text('Stockbit RDN'), findsWidgets);
    expect(find.text('Portfolio Buckets'), findsOneWidget);

    // Switch back to Daily before opening Settings & Bottom Nav tabs.
    await tester.tap(find.text('Daily').first);
    await tester.pumpAndSettle();

    // 5) Settings gear opens SettingsScreen with Currency, Theme & Export tools.
    await tester.tap(find.byTooltip('Settings').first);
    await tester.pumpAndSettle();
    expect(find.text('Display Base Currency'), findsOneWidget);
    expect(find.text('Hide Balances by Default'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Export Ledger Data (JSON)'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Export Ledger Data (CSV)'), findsOneWidget);
    expect(find.text('Export Ledger Data (JSON)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // 6) Categories tab works cleanly (Add Category inside body, not top-right).
    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();
    expect(find.text('Expense Categories'), findsOneWidget);
    expect(find.text('Add Category'), findsOneWidget);
    expect(find.text('Food & Dining'), findsWidgets);

    // 7) Accounts tab renders pure segregated Accounts (no Backup/FX here).
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    expect(find.text('Segregated Containers'), findsOneWidget);
    expect(find.text('Daily Accounts'), findsWidgets);
    expect(find.text('Investment Accounts'), findsWidgets);
    expect(find.textContaining('Buying Power:'), findsOneWidget);
    expect(find.text('Backup & Export'), findsNothing);
    expect(find.text('Base Reporting Currency'), findsNothing);

    await tester.tap(find.text('Investment Accounts').first);
    await tester.pumpAndSettle();
    expect(find.text('Investment Accounts'), findsWidgets);
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reconcile').first);
    await tester.pumpAndSettle();
    expect(find.text('Real-World Cash Balance (IDR)'), findsOneWidget);
    expect(find.text('Balance Adjustment Preview:'), findsOneWidget);
    await tester.tap(find.text('Cancel').first);
    await tester.pumpAndSettle();

    // 8) Analytics tab renders segregated Daily vs Investment analytics.
    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();
    expect(find.text('Monthly Inflow vs. Outflow'), findsOneWidget);
    expect(find.text('Transfers strictly excluded'), findsOneWidget);

    await tester.tap(find.text('Investment Analytics'));
    await tester.pumpAndSettle();
    expect(find.text('NVDA'), findsOneWidget);

    // 9) Record FAB opens mode-adaptive FastTransactionSheet with neutral Move.
    await tester.tap(find.text('Record'));
    await tester.pumpAndSettle();
    expect(find.text('Record Entry'), findsOneWidget);
    expect(find.text('Outflow'), findsOneWidget);
    expect(find.text('Inflow'), findsOneWidget);
    expect(find.text('Move'), findsOneWidget);

    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();
    expect(find.text('From Account'), findsOneWidget);
    expect(find.text('To Account'), findsOneWidget);
    expect(find.text('Record Neutral Transfer'), findsOneWidget);
    expect(find.text('From Category'), findsNothing);
    expect(find.text('To Category'), findsNothing);
  });

  testWidgets(
      'InvestmentTradeFormSection creates new asset from code and name on buy submit',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 4);

    final account = Account(
      id: 'acc-rdn',
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final category = Category(
      id: 'cat-idx',
      name: 'IDX Stocks',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final createdAsset = Asset(
      id: 'asset-bbca',
      ticker: 'BBCA',
      name: 'Bank Central Asia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.fromInt(9500),
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-rdn'))
        .thenAnswer((_) async => const Success(15000000));

    when(
      () => mockInvRepo.createAsset(
        ticker: any(named: 'ticker'),
        name: any(named: 'name'),
        assetClass: any(named: 'assetClass'),
        currency: any(named: 'currency'),
        priceSource: any(named: 'priceSource'),
        externalId: any(named: 'externalId'),
        initialPrice: any(named: 'initialPrice'),
        isManualOverride: any(named: 'isManualOverride'),
      ),
    ).thenAnswer((_) async => Success(createdAsset));

    when(() => mockLedgerRepo.recordAssetBuy(any())).thenAnswer(
      (_) async => Success(
        LedgerTransaction(
          id: 'tx-buy',
          txType: TransactionType.assetBuy,
          occurredAt: now,
          description: 'Buy BBCA',
          baseCurrency: 'IDR',
          txCurrency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
          entries: const [],
        ),
      ),
    );

    var submitted = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: InvestmentTradeFormSection(
                mode: InvestmentEntryMode.buy,
                accounts: [account],
                categories: [category],
                assets: const [],
                onSubmitted: () => submitted = true,
                onError: (msg) => fail('Unexpected error: $msg'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Buying Power: IDR 15.000.000'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
      'bbca',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name'),
      'Bank Central Asia',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Units / Shares'),
      '100',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Unit Price'),
      '9500',
    );
    await tester.tap(find.text('Record Buy Order'));
    await tester.pumpAndSettle();

    expect(submitted, isTrue);
    verify(
      () => mockInvRepo.createAsset(
        ticker: 'BBCA',
        name: 'Bank Central Asia',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        priceSource: PriceSource.yahoo,
        initialPrice: Decimal.fromInt(9500),
      ),
    ).called(1);
    verify(() => mockLedgerRepo.recordAssetBuy(any())).called(1);
  });

  testWidgets(
      'TransferReallocationFormSection auto-fills Frankfurter FX rate and credited amount when toggled ON',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockSync = _MockSyncService();
    final now = DateTime.utc(2026, 12, 8);

    final usdAccount = Account(
      id: 'acc-usd',
      name: 'Moomoo Cash',
      accountType: AccountType.investment,
      currency: 'USD',
      createdAt: now,
      updatedAt: now,
    );
    final idrAccount = Account(
      id: 'acc-idr',
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-usd'))
        .thenAnswer((_) async => const Success(50000));
    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-idr'))
        .thenAnswer((_) async => const Success(1000000));
    when(
      () => mockSync.fetchAndCacheFxRate(
        fromCurrency: 'USD',
        toCurrency: 'IDR',
      ),
    ).thenAnswer((_) async => Success(Decimal.fromInt(16000)));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          priceSyncServiceProvider.overrideWithValue(mockSync),
          allFxRatesProvider.overrideWith((_) => Stream.value(const <FxRate>[])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: TransferReallocationFormSection(
                accounts: [usdAccount, idrAccount],
                onSubmitted: () {},
                onError: (msg) => fail('Unexpected error: $msg'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Use Frankfurter FX rate'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Debit Amount (USD)'),
      '100',
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.textContaining('Live: 1 USD = 16000 IDR'), findsOneWidget);
    final fxField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'FX Rate (1 USD)'),
    );
    expect(fxField.controller?.text, '16000');
    final toField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Credited Amount'),
    );
    expect(toField.controller?.text, '1600000');
  });

  testWidgets(
      'LedgerTransactionTile hides edit/delete actions until swiped left and invokes icon callbacks',
      (tester) async {
    final now = DateTime.utc(2026, 12, 8);
    final tx = LedgerTransaction(
      id: 'tx-swipe',
      txType: TransactionType.withdrawal,
      occurredAt: now,
      description: 'Matcha Latte',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: now,
      entries: [
        LedgerEntry(
          id: 'le-swipe',
          transactionId: 'tx-swipe',
          accountId: 'acc-bca',
          categoryId: 'cat-food',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -55000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
        ),
      ],
    );

    var edited = false;
    var deleted = false;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: LedgerTransactionTile(
              transaction: tx,
              accountNames: const {'acc-bca': 'Bank BCA'},
              categoryNames: const {'cat-food': 'Food'},
              showDate: true,
              onEdit: () => edited = true,
              onDelete: () => deleted = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Uncluttered by default: neither text nor icon buttons are visible yet.
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);

    // Swipe card left to animate open edit and delete icon tray.
    await tester.drag(find.text('Matcha Latte'), const Offset(-140, 0));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(edited, isTrue);

    // Re-open via swipe left and tap delete icon.
    await tester.drag(find.text('Matcha Latte'), const Offset(-140, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(deleted, isTrue);
  });

  testWidgets(
      'Selecting IDR converts foreign USD accounts and records to IDR with Actual USD shown below, and triggers FX sync on currency switch',
      (tester) async {
    final mockSync = _MockSyncService();
    final mockLedgerRepo = _MockLedgerRepository();
    final mockCategoryRepo = _MockCategoryRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final mockDailyAnalytics = _MockDailyAnalyticsRepository();
    final mockInvAnalytics = _MockInvestmentAnalyticsRepository();
    final mockMarketCache = _MockMarketCacheRepository();

    when(() => mockSync.latestSummary)
        .thenReturn(const MarketSyncSummary(state: MarketSyncState.completed));
    when(() => mockSync.statusStream).thenAnswer((_) => const Stream.empty());
    when(() => mockSync.syncIfStale(force: any(named: 'force'))).thenAnswer(
      (_) async => const MarketSyncSummary(state: MarketSyncState.completed),
    );
    when(() => mockMarketCache.setBaseCurrency(any()))
        .thenAnswer((_) async => const Success(null));

    final now = DateTime.utc(2026, 12, 8);
    final monthStart = DateTime.utc(now.year, now.month, 1);

    final idrDailyAccount = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'Bank BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 50000000,
    );
    final usdDailyAccount = AccountWithBalance(
      account: Account(
        id: 'acc-usd-travel',
        name: 'USD Travel',
        accountType: AccountType.daily,
        currency: 'USD',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 10000,
    );
    final usdBrokerAccount = AccountWithBalance(
      account: Account(
        id: 'acc-moomoo',
        name: 'Moomoo Cash',
        accountType: AccountType.investment,
        currency: 'USD',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 50000,
      investedAssetsMinor: 50000,
    );

    final usdCoffeeTx = LedgerTransaction(
      id: 'tx-usd-coffee',
      txType: TransactionType.withdrawal,
      occurredAt: now,
      description: 'Coffee NYC',
      baseCurrency: 'USD',
      txCurrency: 'USD',
      fxRateToBase: Decimal.one,
      createdAt: now,
      entries: [
        LedgerEntry(
          id: 'le-usd-coffee',
          transactionId: 'tx-usd-coffee',
          accountId: 'acc-usd-travel',
          categoryId: 'cat-food',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -1000,
          currency: 'USD',
          fxRateToBase: Decimal.one,
          createdAt: now,
        ),
      ],
    );

    final usdToIdrRate = FxRate(
      baseCurrency: 'USD',
      quoteCurrency: 'IDR',
      rate: Decimal.fromInt(16000),
      source: FxRateSource.frankfurter,
      fetchedAt: now,
    );

    when(
      () => mockLedgerRepo.watchDailyCashFlowSummary(
        monthStart: any(named: 'monthStart'),
        baseCurrency: any(named: 'baseCurrency'),
        accountId: any(named: 'accountId'),
      ),
    ).thenAnswer(
      (_) => Stream.value(
        DailyCashFlowSummary(
          baseCurrency: 'IDR',
          monthStart: monthStart,
          carriedOverMinor: 0,
          monthlyInflowMinor: 0,
          monthlyOutflowMinor: 16000000,
          availableDailyCashMinor: 210000000,
        ),
      ),
    );
    when(
      () => mockCategoryRepo.watchRootCategoryRollups(
        baseCurrency: any(named: 'baseCurrency'),
        accountId: any(named: 'accountId'),
        includeArchived: any(named: 'includeArchived'),
      ),
    ).thenAnswer((_) => Stream.value(const <CategoryRollup>[]));
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value([usdCoffeeTx]));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          priceSyncServiceProvider.overrideWithValue(mockSync),
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          categoryRepositoryProvider.overrideWithValue(mockCategoryRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          dailyAnalyticsRepositoryProvider
              .overrideWithValue(mockDailyAnalytics),
          investmentAnalyticsRepositoryProvider
              .overrideWithValue(mockInvAnalytics),
          marketCacheRepositoryProvider.overrideWithValue(mockMarketCache),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value([usdToIdrRate])),
          allCategoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          accountsWithBalancesProvider.overrideWith(
            (_) => Stream.value([
              idrDailyAccount,
              usdDailyAccount,
              usdBrokerAccount,
            ]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Daily Overview: IDR accounts stay IDR only; USD accounts/tx show IDR + Actual USD.
    expect(find.text('IDR 50.000.000'), findsOneWidget);
    expect(find.text('IDR 1.600.000'), findsOneWidget);
    expect(find.text('Actual: USD 100.00'), findsOneWidget);
    expect(find.text('-IDR 160.000'), findsOneWidget);
    expect(find.text('Actual: -USD 10.00'), findsOneWidget);

    // Switch to Investments workspace and verify Brokerage card dual currency.
    await tester.tap(find.text('Investments'));
    await tester.pumpAndSettle();
    expect(find.text('IDR 16.000.000'), findsOneWidget);
    expect(find.text('Actual: USD 1,000.00'), findsOneWidget);
    expect(find.text('Cash: IDR 8.000.000'), findsOneWidget);

    // Switch to Accounts tab and verify Account Reconcile Cards convert to IDR
    // with native Actual USD figures underneath.
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    expect(find.text('Actual: USD 100.00'), findsOneWidget);
    expect(find.text('Actual: USD 1,000.00'), findsOneWidget);
    expect(find.text('Buying Power: IDR 8.000.000'), findsOneWidget);
    expect(find.text('Invested: IDR 8.000.000'), findsOneWidget);
    expect(find.text('Actual: USD 500.00'), findsNWidgets(2));

    // Switching menu currency persists selection and triggers FX sync.
    await tester.tap(find.text('Base: IDR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('USD').last);
    await tester.pumpAndSettle();
    verify(() => mockMarketCache.setBaseCurrency('USD')).called(1);
    verify(() => mockSync.syncIfStale(force: true)).called(1);
  });
}
