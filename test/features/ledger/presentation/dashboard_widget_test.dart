import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/theme/widgets/app_tab_header.dart';
import 'package:moneymanager_mobile/core/theme/widgets/category_cap_icon.dart';
import 'package:moneymanager_mobile/core/theme/widgets/workspace_drawer.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/daily_analytics_repository.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/investment_analytics_repository.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_panels.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_ledger_item.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/repositories/category_repository.dart';
import 'package:moneymanager_mobile/features/categories/presentation/screens/category_explorer_screen.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/category_rollup_header_card.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/holding_summary_tile.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_position.dart';
import 'package:moneymanager_mobile/features/investments/domain/repositories/investment_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/analytics_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/fast_transaction_sheet.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/home_shell.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/transaction_detail_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/transactions_history_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/asset_picker_field.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/category_picker_field.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/daily_overview_body.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/deposit_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/investment_overview_body.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/investment_trade_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/net_worth_summary_card.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/root_category_breakdown_list.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/simple_cash_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transfer_reallocation_form_section.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_api_key_store.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/price_sync_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_repository.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/screens/recurring_builder_screen.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/screens/recurring_workflows_screen.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/widgets/pending_due_confirmation_sheet.dart';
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

class _MockRecurringRepository extends Mock implements RecurringRepository {}

class _FakeMarketApiKeyStore implements MarketApiKeyStore {
  final Map<String, String> _keys = {};

  @override
  Future<Map<String, String>> readAllKeys(Iterable<String> keys) async =>
      {for (final k in keys) k: _keys[k] ?? ''};

  @override
  Future<String> readKey(String key) async => _keys[key] ?? '';

  @override
  Future<void> writeAllKeys(Map<String, String> entries) async {
    for (final entry in entries.entries) {
      await writeKey(entry.key, entry.value);
    }
  }

  @override
  Future<void> writeKey(String key, String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _keys.remove(key);
    } else {
      _keys[key] = trimmed;
    }
  }
}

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
    registerFallbackValue(
      RecordWithdrawalCommand(
        accountId: 'a',
        lines: const [
          CategorySplitAllocation(categoryId: 'c', amountMinor: 100),
        ],
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      UpdateWithdrawalCommand(
        transactionId: 'tx',
        accountId: 'a',
        lines: const [
          CategorySplitAllocation(categoryId: 'c', amountMinor: 100),
        ],
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordDepositCommand(
        accountId: 'a',
        amountMinor: 100,
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordAccountTransferCommand(
        fromAccountId: 'a',
        toAccountId: 'b',
        fromAmountMinor: 100,
        toAmountMinor: 100,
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
    when(
      () => mockMarketCache.getSetting(
        any(),
        defaultValue: any(named: 'defaultValue'),
      ),
    ).thenAnswer((_) async => const Success(''));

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
        monthStart: any(named: 'monthStart'),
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
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value([sampleTx]));

    when(
      () => mockDailyAnalytics.watchDailyAnalytics(
        monthsBack: any(named: 'monthsBack'),
        daysBack: any(named: 'daysBack'),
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
        daysBack: any(named: 'daysBack'),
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
          marketApiKeyStoreProvider.overrideWithValue(_FakeMarketApiKeyStore()),
          priceSyncServiceProvider.overrideWithValue(mockSync),
          recurringWorkflowsProvider
              .overrideWith((_) => Stream.value(const <RecurringWorkflow>[])),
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
    expect(find.text('IDR 54,200,000'), findsWidgets);
    expect(find.textContaining('carried over from'), findsOneWidget);
    expect(find.text('+32,000,000'), findsOneWidget);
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
    expect(find.text('+12,000,000'), findsOneWidget);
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

    // 4) Switch to Investments workspace via hamburger drawer.
    await tester.tap(find.byTooltip('Workspaces').first);
    await tester.pumpAndSettle();
    expect(find.byType(WorkspaceDrawer), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(WorkspaceDrawer),
        matching: find.text('Investments'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Total Portfolio Value'), findsOneWidget);
    expect(find.text('Brokerage Accounts'), findsOneWidget);
    expect(find.text('Stockbit RDN'), findsWidgets);
    expect(find.text('Portfolio Buckets'), findsOneWidget);

    // Switch back to Daily Expenses before opening Settings & Bottom Nav tabs.
    await tester.tap(find.byTooltip('Workspaces').first);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(WorkspaceDrawer),
        matching: find.text('Daily Expenses'),
      ),
    );
    await tester.pumpAndSettle();

    // 5) Settings gear opens SettingsScreen with Currency, Theme & Export tools.
    await tester.tap(find.byTooltip('Settings').first);
    await tester.pumpAndSettle();
    expect(find.text('Display Base Currency'), findsOneWidget);
    expect(find.text('Hide Balances by Default'), findsOneWidget);
    final settingsScroll = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('EODHD API Key'),
      200,
      scrollable: settingsScroll,
    );
    expect(find.text('Finnhub API Key'), findsOneWidget);
    expect(find.text('Twelve Data API Key'), findsOneWidget);
    expect(find.text('EODHD API Key'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Export Ledger Data (JSON)'),
      200,
      scrollable: settingsScroll,
    );
    expect(find.text('Export Ledger Data (CSV)'), findsOneWidget);
    expect(find.text('Export Ledger Data (JSON)'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // 6) Categories tab works cleanly (Add Category inside body, not top-right)
    // and shows Daily Expenses + Available Daily Cash instead of Total Monthly Budget.
    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();
    expect(find.text('Daily Expenses'), findsWidgets);
    expect(find.text('Available Daily Cash'), findsOneWidget);
    expect(find.text('TOTAL MONTHLY BUDGET'), findsNothing);
    expect(find.text('Expense Categories'), findsOneWidget);
    expect(find.text('Add Category'), findsOneWidget);
    expect(find.text('Food & Dining'), findsWidgets);

    // 7) Accounts tab renders pure segregated Accounts (no Backup/FX here).
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    expect(find.text('Daily Accounts'), findsWidgets);
    expect(find.text('Investment Accounts'), findsWidgets);
    expect(find.text('Buying Power'), findsOneWidget);
    expect(find.text('Invested'), findsWidgets);
    expect(find.text('Double-entry verified'), findsNothing);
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

    // 8) Analytics tab renders segregated Daily vs Investment analytics
    // and shows 1W..All timeframe strip in the body (outside header).
    await tester.tap(find.text('Analytics').last);
    await tester.pumpAndSettle();
    expect(find.text('Cashflow & Burn Rate'), findsOneWidget);
    expect(find.text('1W'), findsOneWidget);
    expect(find.text('1M'), findsOneWidget);
    expect(find.text('6M'), findsOneWidget);
    expect(find.text('1Y'), findsOneWidget);
    expect(find.text('5Y'), findsOneWidget);
    expect(find.text('All'), findsWidgets);

    await tester.tap(find.text('1W'));
    await tester.pumpAndSettle();
    verify(
      () => mockDailyAnalytics.watchDailyAnalytics(
        monthsBack: null,
        daysBack: 7,
        baseCurrency: 'IDR',
      ),
    ).called(1);

    await tester.tap(
      find.descendant(
        of: find.byType(AnalyticsScreen),
        matching: find.byTooltip('Workspaces'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(WorkspaceDrawer),
        matching: find.text('Investments'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('NVDA'), findsOneWidget);

    // Because workspace is synced globally, Categories & + Record reflect Investments too.
    await tester.tap(find.text('Categories').last);
    await tester.pumpAndSettle();
    expect(find.text('Investment Folders'), findsOneWidget);

    // Switch back to Daily Expenses before testing Daily + Record sheet.
    await tester.tap(
      find.descendant(
        of: find.byType(CategoryExplorerScreen),
        matching: find.byTooltip('Workspaces'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(WorkspaceDrawer),
        matching: find.text('Daily Expenses'),
      ),
    );
    await tester.pumpAndSettle();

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

    expect(find.textContaining('Buying Power: IDR 15,000,000'), findsOneWidget);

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
    await tester.ensureVisible(find.text('Record Buy Order'));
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
      'InvestmentTradeFormSection calculates and submits brokerage fee as percentage of gross (units * price)',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 15);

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
    final asset = Asset(
      id: 'asset-bbca',
      ticker: 'BBCA',
      name: 'Bank Central Asia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.fromInt(10000),
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-rdn'))
        .thenAnswer((_) async => const Success(15000000));
    when(() => mockLedgerRepo.recordAssetBuy(any())).thenAnswer(
      (_) async => Success(
        LedgerTransaction(
          id: 'tx-buy-pct',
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
                assets: [asset],
                onSubmitted: () => submitted = true,
                onError: (msg) => fail('Unexpected error: $msg'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Units / Shares'),
      '100',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Unit Price'),
      '10000',
    );
    await tester.tap(find.text('Fee (% of Gross)'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Brokerage Fee (% of Units × Price)'),
      '0.15',
    );
    await tester.pumpAndSettle();

    // 100 * 10,000 = 1,000,000; 0.15% = 1,500; total cash impact = 1,001,500
    expect(find.text('Calculated Fee: IDR 1,500'), findsOneWidget);
    expect(find.text('Total Cash Impact: -IDR 1,001,500'), findsOneWidget);

    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.tap(find.text('Record Buy Order'));
    await tester.pumpAndSettle();

    expect(submitted, isTrue);
    final captured = verify(
      () => mockLedgerRepo.recordAssetBuy(captureAny()),
    ).captured.single as RecordAssetBuyCommand;
    expect(captured.feeMinor, 1500);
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
    expect(toField.controller?.text, '1,600,000');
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
    when(
      () => mockMarketCache.getSetting(
        any(),
        defaultValue: any(named: 'defaultValue'),
      ),
    ).thenAnswer((_) async => const Success(''));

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
      investedCostBasisMinor: 50000,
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
        monthStart: any(named: 'monthStart'),
        includeArchived: any(named: 'includeArchived'),
      ),
    ).thenAnswer((_) => Stream.value(const <CategoryRollup>[]));
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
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
          marketApiKeyStoreProvider.overrideWithValue(_FakeMarketApiKeyStore()),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value([usdToIdrRate])),
          allCategoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          recurringWorkflowsProvider
              .overrideWith((_) => Stream.value(const <RecurringWorkflow>[])),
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
    expect(find.text('IDR 50,000,000'), findsOneWidget);
    expect(find.text('IDR 1,600,000'), findsOneWidget);
    expect(find.text('Actual: USD 100.00'), findsOneWidget);
    expect(find.text('-IDR 160,000'), findsOneWidget);
    expect(find.text('Actual: -USD 10.00'), findsOneWidget);

    // Switch to Investments workspace via hamburger drawer and verify Brokerage card dual currency.
    await tester.tap(find.byTooltip('Workspaces').first);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(WorkspaceDrawer),
        matching: find.text('Investments'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('IDR 16,000,000'), findsOneWidget);
    expect(find.text('Actual: USD 1,000.00'), findsOneWidget);
    expect(find.text('Cash: IDR 8,000,000'), findsOneWidget);

    // Switch to Accounts tab and verify Account Reconcile Cards convert to IDR
    // with native Actual USD figures underneath.
    await tester.tap(find.text('Accounts').last);
    await tester.pumpAndSettle();
    expect(find.text('Actual: USD 100.00'), findsOneWidget);
    expect(find.text('Actual: USD 1,000.00'), findsOneWidget);
    expect(find.text('Buying Power'), findsOneWidget);
    expect(find.text('Invested'), findsWidgets);
    expect(find.text('IDR 8,000,000'), findsNWidgets(2));
    expect(find.text('Actual: USD 500.00'), findsNWidgets(2));
    expect(find.text('Double-entry verified'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Buying Power')).dy,
      lessThan(tester.getTopLeft(find.text('Invested').last).dy),
    );

    // Switching menu currency persists selection and triggers FX sync.
    await tester.tap(find.byTooltip('Switch base currency').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('USD').last);
    await tester.pumpAndSettle();
    verify(() => mockMarketCache.setBaseCurrency('USD')).called(1);
    verify(() => mockSync.syncIfStale(force: true)).called(1);
  });

  testWidgets(
      'SimpleCashFormSection hierarchical CategoryPickerField disambiguates duplicate subcategory names under different parents',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final now = DateTime.utc(2026, 12, 8);

    final dailyAccount = Account(
      id: 'acc-bca',
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );

    final food = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      depth: 0,
      createdAt: now,
      updatedAt: now,
    );
    final transport = Category(
      id: 'cat-transport',
      name: 'Transport',
      categoryType: CategoryType.expense,
      depth: 0,
      createdAt: now,
      updatedAt: now,
    );
    final foodGrab = Category(
      id: 'cat-food-grab',
      parentId: 'cat-food',
      name: 'Grab',
      categoryType: CategoryType.expense,
      depth: 1,
      createdAt: now,
      updatedAt: now,
    );
    final foodGojek = Category(
      id: 'cat-food-gojek',
      parentId: 'cat-food',
      name: 'Gojek',
      categoryType: CategoryType.expense,
      depth: 1,
      createdAt: now,
      updatedAt: now,
    );
    final transportGrab = Category(
      id: 'cat-transport-grab',
      parentId: 'cat-transport',
      name: 'Grab',
      categoryType: CategoryType.expense,
      depth: 1,
      createdAt: now,
      updatedAt: now,
    );
    final transportGojek = Category(
      id: 'cat-transport-gojek',
      parentId: 'cat-transport',
      name: 'Gojek',
      categoryType: CategoryType.expense,
      depth: 1,
      createdAt: now,
      updatedAt: now,
    );

    RecordWithdrawalCommand? submittedCmd;
    when(() => mockLedgerRepo.recordWithdrawal(any())).thenAnswer((inv) async {
      submittedCmd = inv.positionalArguments.first as RecordWithdrawalCommand;
      return Success(
        LedgerTransaction(
          id: 'tx-1',
          txType: TransactionType.withdrawal,
          occurredAt: now,
          description: '',
          baseCurrency: 'IDR',
          txCurrency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
          entries: const [],
        ),
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SimpleCashFormSection(
                isAdjustment: false,
                accounts: [dailyAccount],
                // Deliberately pass DB depth-first order (roots first, then mixed children).
                categories: [
                  food,
                  transport,
                  foodGojek,
                  transportGojek,
                  foodGrab,
                  transportGrab,
                ],
                quickCategories: [foodGrab, transportGrab],
                onSubmitted: () {},
                onError: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Quick pills distinguish duplicate names via full parent path.
    expect(find.text('Food › Grab'), findsOneWidget);
    expect(find.text('Transport › Grab'), findsOneWidget);

    // Open custom hierarchical CategoryPickerSheet.
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();

    expect(find.text('Select Category'), findsOneWidget);
    expect(find.text('Grab'), findsNWidgets(2));
    expect(find.text('Gojek'), findsNWidgets(2));

    // Filter down specifically to Transport -> Grab.
    await tester.enterText(
      find.widgetWithText(TextField, 'Search (e.g. food grab or transport)'),
      'transport grab',
    );
    await tester.pumpAndSettle();

    expect(find.text('Grab'), findsOneWidget);
    await tester.tap(find.text('Grab'));
    await tester.pumpAndSettle();

    // Selector displays full parent breadcrumb + Grab (plus quick pill).
    expect(
      find.textContaining('Transport › Grab', findRichText: true),
      findsAtLeastNWidgets(1),
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      '45000',
    );
    await tester.tap(find.text('Record Outflow'));
    await tester.pumpAndSettle();

    expect(submittedCmd, isNotNull);
    expect(submittedCmd!.lines.single.categoryId, 'cat-transport-grab');
    expect(submittedCmd!.lines.single.amountMinor, 45000);
  });

  testWidgets(
      'SimpleCashFormSection manual Date picker submits chosen past date',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final now = DateTime.utc(2026, 12, 8);
    final localToday = DateTime.now();
    final targetDay = localToday.day == 1 ? 2 : 1;

    final dailyAccount = Account(
      id: 'acc-bca',
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final food = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      depth: 0,
      createdAt: now,
      updatedAt: now,
    );

    RecordWithdrawalCommand? submittedCmd;
    when(() => mockLedgerRepo.recordWithdrawal(any())).thenAnswer((inv) async {
      submittedCmd = inv.positionalArguments.first as RecordWithdrawalCommand;
      return Success(
        LedgerTransaction(
          id: 'tx-backdated',
          txType: TransactionType.withdrawal,
          occurredAt: submittedCmd!.occurredAt,
          description: '',
          baseCurrency: 'IDR',
          txCurrency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
          entries: const [],
        ),
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SimpleCashFormSection(
                isAdjustment: false,
                accounts: [dailyAccount],
                categories: [food],
                onSubmitted: () {},
                onError: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Defaults to Today and opens manual date picker on tap.
    expect(find.textContaining('Today'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.edit_calendar_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('$targetDay'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Today'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      '25000',
    );
    await tester.tap(find.text('Record Outflow'));
    await tester.pumpAndSettle();

    expect(submittedCmd, isNotNull);
    expect(submittedCmd!.occurredAt.toLocal().day, targetDay);
    expect(submittedCmd!.occurredAt.toLocal().month, localToday.month);
    expect(submittedCmd!.occurredAt.toLocal().year, localToday.year);
  });

  test('computeHistoryPeriodWindow and stepHistoryAnchor bound each timeframe',
      () {
    final anchor = DateTime(2026, 10, 15); // Thursday

    final daily = computeHistoryPeriodWindow(HistoryTimeframe.daily, anchor);
    expect(daily.startLocal, DateTime(2026, 10, 15));
    expect(daily.endInclusiveLocal, DateTime(2026, 10, 15));
    expect(daily.toUtc, DateTime(2026, 10, 16).toUtc());
    expect(
      stepHistoryAnchor(anchor, HistoryTimeframe.daily, -1),
      DateTime(2026, 10, 14),
    );
    expect(
      stepHistoryAnchor(anchor, HistoryTimeframe.daily, 1),
      DateTime(2026, 10, 16),
    );

    final weekly = computeHistoryPeriodWindow(HistoryTimeframe.weekly, anchor);
    expect(weekly.startLocal, DateTime(2026, 10, 12)); // Monday
    expect(weekly.endInclusiveLocal, DateTime(2026, 10, 18)); // Sunday
    expect(weekly.toUtc, DateTime(2026, 10, 19).toUtc());

    final monthly =
        computeHistoryPeriodWindow(HistoryTimeframe.monthly, anchor);
    expect(monthly.startLocal, DateTime(2026, 10, 1));
    expect(monthly.endInclusiveLocal, DateTime(2026, 10, 31));
    expect(monthly.toUtc, DateTime(2026, 11, 1).toUtc());
    expect(
      stepHistoryAnchor(DateTime(2026, 1, 31), HistoryTimeframe.monthly, 1),
      DateTime(2026, 2, 28),
    );

    final yearly = computeHistoryPeriodWindow(HistoryTimeframe.yearly, anchor);
    expect(yearly.startLocal, DateTime(2026, 1, 1));
    expect(yearly.endInclusiveLocal, DateTime(2026, 12, 31));
    expect(yearly.toUtc, DateTime(2027, 1, 1).toUtc());

    final all = computeHistoryPeriodWindow(HistoryTimeframe.all, anchor);
    expect(all.fromUtc, isNull);
    expect(all.toUtc, isNull);

    final custom = computeHistoryPeriodWindow(
      HistoryTimeframe.custom,
      anchor,
      customRange: (
        start: DateTime(2026, 10, 3),
        end: DateTime(2026, 10, 10),
      ),
    );
    expect(custom.startLocal, DateTime(2026, 10, 3));
    expect(custom.endInclusiveLocal, DateTime(2026, 10, 10));
    expect(custom.fromUtc, DateTime(2026, 10, 3).toUtc());
    expect(custom.toUtc, DateTime(2026, 10, 11).toUtc());
  });

  testWidgets(
      'TransactionsHistoryScreen supports swipe right (-1) and swipe left (+1) across Daily/Weekly/Monthly/Yearly and disables swipe on All',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value(const <LedgerTransaction>[]));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const <FxRate>[])),
          allCategoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          recurringWorkflowsProvider
              .overrideWith((_) => Stream.value(const <RecurringWorkflow>[])),
          accountsWithBalancesProvider.overrideWith(
            (_) => Stream.value(const <AccountWithBalance>[]),
          ),
          historyAnchorDateProvider.overrideWith((_) => DateTime(2026, 10, 15)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const TransactionsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Monthly (default): OCTOBER 2026; swipe right -> SEPTEMBER 2026; swipe left -> OCTOBER 2026.
    expect(find.text('OCTOBER 2026'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('SEPTEMBER 2026'), findsOneWidget);

    await tester.fling(find.byType(ListView), const Offset(-260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('OCTOBER 2026'), findsOneWidget);

    // Daily: shows full date, swipe right -> -1 day, swipe left -> +1 day.
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
    expect(find.text('THU, OCT 15, 2026'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('WED, OCT 14, 2026'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(-260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('THU, OCT 15, 2026'), findsOneWidget);

    // Weekly: shows date range for the week, swipe right -> previous week.
    await tester.tap(find.text('Weekly'));
    await tester.pumpAndSettle();
    expect(find.text('OCT 12 – 18, 2026'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('OCT 5 – 11, 2026'), findsOneWidget);

    // Yearly: shows year, swipe right -> 2025, swipe left -> 2026.
    await tester.tap(find.text('Yearly'));
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('2025'), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(-260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);

    // All: no chevrons, swipe disabled.
    await tester.tap(find.text('All').last);
    await tester.pumpAndSettle();
    expect(find.text('ALL TIME'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    await tester.fling(find.byType(ListView), const Offset(260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('ALL TIME'), findsOneWidget);
  });

  testWidgets(
      'TransactionsHistoryScreen allows picking a custom date range and filters transactions to that range',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    DateTime? lastFrom;
    DateTime? lastTo;
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((inv) {
      lastFrom = inv.namedArguments[#from] as DateTime?;
      lastTo = inv.namedArguments[#to] as DateTime?;
      return Stream.value(const <LedgerTransaction>[]);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const <FxRate>[])),
          allCategoriesProvider
              .overrideWith((_) => Stream.value(const <Category>[])),
          recurringWorkflowsProvider
              .overrideWith((_) => Stream.value(const <RecurringWorkflow>[])),
          accountsWithBalancesProvider.overrideWith(
            (_) => Stream.value(const <AccountWithBalance>[]),
          ),
          historyAnchorDateProvider.overrideWith((_) => DateTime(2026, 10, 15)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const TransactionsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Select Date Range'));
    await tester.pumpAndSettle();

    expect(find.byType(DateRangePickerDialog), findsOneWidget);
    await tester.tap(find.text('3').first);
    await tester.tap(find.text('10').first);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('OCT 3 – 10, 2026'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(lastFrom, DateTime(2026, 10, 3).toUtc());
    expect(lastTo, DateTime(2026, 10, 11).toUtc());
  });

  testWidgets(
      'RootCategoryBreakdownList shows positive total monthly spend for uncapped expense categories',
      (tester) async {
    final now = DateTime.utc(2026, 12, 9);
    final uncappedFood = Category(
      id: 'cat-food-uncapped',
      name: 'Food & Dining',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final rollup = CategoryRollup(
      category: uncappedFood,
      baseCurrency: 'IDR',
      uninvestedCashMinor: -100000,
      uninvestedCashByCurrency: const {'IDR': -100000},
      totalInvestedMinor: 0,
      currentPortfolioValueMinor: 0,
      unrealizedPlMinor: 0,
      unrealizedPlPercent: Decimal.zero,
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
      spentThisMonthMinor: 100000,
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: RootCategoryBreakdownList(
              rollups: [rollup],
              onSelectCategory: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('IDR 100,000'), findsOneWidget);
    expect(find.text('-IDR 100,000'), findsNothing);
    expect(find.text('Incl. subcategories'), findsNothing);
    expect(find.text('Expense'), findsNothing);
    expect(find.textContaining('Left:'), findsNothing);
  });

  testWidgets(
      'RootCategoryBreakdownList renders budget cap progress circle shifting green -> yellow -> orange -> red',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final now = DateTime.utc(2026, 12, 9);
    CategoryRollup makeCapped(String id, String name, int spent) {
      return CategoryRollup(
        category: Category(
          id: id,
          name: name,
          categoryType: CategoryType.expense,
          monthlyBudgetCapMinor: 100000,
          createdAt: now,
          updatedAt: now,
        ),
        baseCurrency: 'IDR',
        uninvestedCashMinor: -spent,
        uninvestedCashByCurrency: {'IDR': -spent},
        totalInvestedMinor: 0,
        currentPortfolioValueMinor: 0,
        unrealizedPlMinor: 0,
        unrealizedPlPercent: Decimal.zero,
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        spentThisMonthMinor: spent,
        effectiveMonthlyBudgetCapMinor: 100000,
      );
    }

    const colors = AppColors.light;
    expect(
      CategoryCapIcon.ringColorForUsage(
        spentMinor: 25000,
        capMinor: 100000,
        colors: colors,
        brightness: Brightness.light,
      ),
      colors.gain,
    );
    expect(
      CategoryCapIcon.ringColorForUsage(
        spentMinor: 55000,
        capMinor: 100000,
        colors: colors,
        brightness: Brightness.light,
      ),
      const Color(0xFFCA8A04),
    );
    expect(
      CategoryCapIcon.ringColorForUsage(
        spentMinor: 85000,
        capMinor: 100000,
        colors: colors,
        brightness: Brightness.light,
      ),
      const Color(0xFFEA580C),
    );
    expect(
      CategoryCapIcon.ringColorForUsage(
        spentMinor: 120000,
        capMinor: 100000,
        colors: colors,
        brightness: Brightness.light,
      ),
      colors.loss,
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: RootCategoryBreakdownList(
                rollups: [
                  makeCapped('c1', 'Coffee', 25000),
                  makeCapped('c2', 'Dining', 120000),
                ],
                onSelectCategory: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CategoryCapIcon), findsNWidgets(2));
    expect(
      find.bySemanticsLabel(RegExp(r'25% of category budget cap used')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'120% of category budget cap used')),
      findsOneWidget,
    );
    expect(find.text('Expense'), findsNothing);
    expect(find.textContaining('Left:'), findsNothing);
    expect(find.text('Incl. subcategories'), findsNothing);
    semantics.dispose();
  });

  testWidgets(
      'DailyAnalyticsPanel Expense Breakdown vs Caps shows percentages for both capped and uncapped categories',
      (tester) async {
    final summary = DailyAnalyticsSummary(
      baseCurrency: 'IDR',
      totalInflowMinor: 5000000,
      totalOutflowMinor: 2000000,
      liquidDailyCashMinor: 3000000,
      monthlySeries: const [],
      expenseBreakdown: [
        AllocationBreakdownItem(
          id: 'food',
          name: 'Food',
          amountMinor: 1500000,
          sharePercent: Decimal.parse('75.5'),
          budgetCapMinor: 1000000, // 150% of cap (over cap)
        ),
        AllocationBreakdownItem(
          id: 'transport',
          name: 'Transport',
          amountMinor: 500000,
          sharePercent: Decimal.parse('24.5'),
        ),
      ],
      cashTrendSeries: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: DailyAnalyticsPanel(summary: summary),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Expense Breakdown vs. Caps'), findsOneWidget);
    expect(find.text('75.5% of spend'), findsOneWidget);
    expect(find.text('150% of cap'), findsOneWidget);
    expect(find.text('24.5% of spend'), findsOneWidget);
  });

  testWidgets(
      'CategoryExplorerScreen scopes records to current month, supports swipe edit/delete, and navigates to filtered Record History',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final now = DateTime.now();
    final curMonthDate = DateTime.utc(now.year, now.month, 5);
    final food = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 1000000,
      budgetCapCurrency: 'IDR',
      createdAt: curMonthDate,
      updatedAt: curMonthDate,
    );
    final foodRollup = CategoryRollup(
      category: food,
      baseCurrency: 'IDR',
      uninvestedCashMinor: -35000,
      uninvestedCashByCurrency: const {'IDR': -35000},
      totalInvestedMinor: 0,
      currentPortfolioValueMinor: 0,
      unrealizedPlMinor: 0,
      unrealizedPlPercent: Decimal.zero,
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
      spentThisMonthMinor: 35000,
      effectiveMonthlyBudgetCapMinor: 1000000,
    );
    final bca = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: curMonthDate,
        updatedAt: curMonthDate,
      ),
      cashBalanceMinor: 500000,
    );
    final curMonthTx = LedgerTransaction(
      id: 'tx-lunch',
      txType: TransactionType.withdrawal,
      occurredAt: curMonthDate,
      description: 'Nasi Goreng',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: curMonthDate,
      entries: [
        LedgerEntry(
          id: 'le-lunch',
          transactionId: 'tx-lunch',
          accountId: 'acc-bca',
          categoryId: 'cat-food',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -35000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: curMonthDate,
        ),
      ],
    );

    final recordedCalls =
        <({DateTime? from, DateTime? to, String? categoryId})>[];
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((inv) {
      recordedCalls.add(
        (
          from: inv.namedArguments[#from] as DateTime?,
          to: inv.namedArguments[#to] as DateTime?,
          categoryId: inv.namedArguments[#categoryId] as String?,
        ),
      );
      return Stream.value([curMonthTx]);
    });
    when(() => mockLedgerRepo.deleteTransaction('tx-lunch'))
        .thenAnswer((_) async => const Success(null));

    final container = ProviderContainer(
      overrides: [
        ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
        baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
        allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
        accountsWithBalancesProvider.overrideWith((_) => Stream.value([bca])),
        allCategoriesProvider.overrideWith((_) => Stream.value([food])),
        categoryRollupFamily('cat-food')
            .overrideWith((_) => Stream.value(foodRollup)),
        childCategoryRollupsFamily('cat-food')
            .overrideWith((_) => Stream.value(const [])),
        holdingsInSubtreeFamily('cat-food')
            .overrideWith((_) => Stream.value(const [])),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CategoryExplorerScreen(categoryId: 'cat-food'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final expectedFrom = DateTime(now.year, now.month, 1).toUtc();
    final expectedTo = DateTime(now.year, now.month + 1, 1).toUtc();
    expect(
      recordedCalls.any(
        (c) =>
            c.categoryId == 'cat-food' &&
            c.from == expectedFrom &&
            c.to == expectedTo,
      ),
      isTrue,
    );
    expect(find.text('This month'), findsOneWidget);
    expect(find.text('Nasi Goreng'), findsOneWidget);

    // Swipe left to reveal Edit & Delete buttons and delete transaction.
    await tester.drag(find.text('Nasi Goreng'), const Offset(-140, 0));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    expect(find.text('Delete Transaction?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    verify(() => mockLedgerRepo.deleteTransaction('tx-lunch')).called(1);

    // Tap History -> opens Record History filtered by Food across All time.
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Record History'), findsOneWidget);
    expect(container.read(historyCategoryFilterProvider), 'cat-food');
    expect(container.read(historyTimeframeProvider), HistoryTimeframe.all);

    final categoryTextFinder = find.descendant(
      of: find.byType(TransactionsHistoryScreen),
      matching: find.text('Food'),
    ).first;
    final allTypesFinder = find.text('All Types');
    expect(categoryTextFinder, findsOneWidget);
    expect(
      tester.getTopLeft(categoryTextFinder).dy,
      greaterThan(tester.getBottomLeft(allTypesFinder).dy),
    );

    // Back button is a borderless arrow icon (no Container box).
    final backIconFinder = find.byIcon(Icons.arrow_back).first;
    expect(
      find.ancestor(of: backIconFinder, matching: find.byType(Container)),
      findsOneWidget, // Only the sticky header Container itself, no inner button box.
    );

    // Tapping close icon clears category filter to 'All categories'.
    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pumpAndSettle();
    expect(container.read(historyCategoryFilterProvider), isNull);
    expect(find.text('All categories'), findsOneWidget);

    // Multi-select category picker in Record History filters records to only
    // selected categories and formats slash paths (`Food / Grab / GrabFood`).
    final grab = Category(
      id: 'cat-grab',
      name: 'Grab',
      parentId: 'cat-food',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final grabFood = Category(
      id: 'cat-grabfood',
      name: 'GrabFood',
      parentId: 'cat-grab',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final transport = Category(
      id: 'cat-transport',
      name: 'Transport',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final utilities = Category(
      id: 'cat-utilities',
      name: 'Utilities',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );

    final grabFoodTx = LedgerTransaction(
      id: 'tx-gf',
      txType: TransactionType.withdrawal,
      occurredAt: curMonthDate,
      description: 'Ayam Geprek',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: curMonthDate,
      entries: [
        LedgerEntry(
          id: 'le-gf',
          transactionId: 'tx-gf',
          accountId: 'acc-bca',
          categoryId: 'cat-grabfood',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -40000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: curMonthDate,
        ),
      ],
    );
    final transportTx = LedgerTransaction(
      id: 'tx-tr',
      txType: TransactionType.withdrawal,
      occurredAt: curMonthDate,
      description: 'MRT Ticket',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: curMonthDate,
      entries: [
        LedgerEntry(
          id: 'le-tr',
          transactionId: 'tx-tr',
          accountId: 'acc-bca',
          categoryId: 'cat-transport',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -14000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: curMonthDate,
        ),
      ],
    );
    final utilTx = LedgerTransaction(
      id: 'tx-ut',
      txType: TransactionType.withdrawal,
      occurredAt: curMonthDate,
      description: 'Water Bill',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: curMonthDate,
      entries: [
        LedgerEntry(
          id: 'le-ut',
          transactionId: 'tx-ut',
          accountId: 'acc-bca',
          categoryId: 'cat-utilities',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -90000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: curMonthDate,
        ),
      ],
    );

    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value([grabFoodTx, transportTx, utilTx]));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
          accountsWithBalancesProvider
              .overrideWith((_) => Stream.value([bca])),
          allCategoriesProvider.overrideWith(
            (_) => Stream.value([food, grab, grabFood, transport, utilities]),
          ),
          historyTimeframeProvider.overrideWith((_) => HistoryTimeframe.all),
          historyTypeFilterProvider.overrideWith((_) => HistoryTypeFilter.all),
          historyCategoryFilterProvider.overrideWith((_) => null),
          historyCategoryFiltersProvider.overrideWith((_) => const {}),
        ],
        child: MaterialApp(
          key: const ValueKey('nested-history-filter'),
          theme: AppTheme.light(),
          home: const TransactionsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open multi-select picker from 'All categories'.
    await tester.tap(find.text('All categories'));
    await tester.pumpAndSettle();
    expect(find.text('Select Categories'), findsOneWidget);

    await tester.tap(find.text('GrabFood'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transport'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply (2)'));
    await tester.pumpAndSettle();

    final nestedFinder = find.text('Food / Grab / GrabFood, Transport');
    expect(nestedFinder, findsOneWidget);
    expect(
      tester.getTopLeft(nestedFinder).dy,
      greaterThan(tester.getBottomLeft(find.text('All Types')).dy),
    );

    // Records list shows only selected categories and hides Utilities.
    expect(find.text('Ayam Geprek'), findsOneWidget);
    expect(find.text('MRT Ticket'), findsOneWidget);
    expect(find.text('Water Bill'), findsNothing);
  });

  testWidgets(
      'Tapping record in TransactionsHistoryScreen opens TransactionDetailScreen with trade Fee/Tax details and Delete pops back',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.now();
    final txDate = DateTime.utc(now.year, now.month, 6, 9, 30);

    final bca = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'Bank BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: txDate,
        updatedAt: txDate,
      ),
      cashBalanceMinor: 5000000,
    );
    final rdn = AccountWithBalance(
      account: Account(
        id: 'acc-rdn',
        name: 'Stockbit RDN',
        accountType: AccountType.investment,
        currency: 'IDR',
        createdAt: txDate,
        updatedAt: txDate,
      ),
      cashBalanceMinor: 2000000,
    );
    final coffeeCat = Category(
      id: 'cat-coffee',
      name: 'Coffee',
      categoryType: CategoryType.expense,
      createdAt: txDate,
      updatedAt: txDate,
    );
    final stocksCat = Category(
      id: 'cat-stocks',
      name: 'IDX Stocks',
      categoryType: CategoryType.investment,
      createdAt: txDate,
      updatedAt: txDate,
    );
    final bbca = Asset(
      id: 'asset-bbca',
      ticker: 'BBCA',
      name: 'Bank Central Asia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      lastPrice: Decimal.fromInt(10000),
      createdAt: txDate,
      updatedAt: txDate,
    );

    final coffeeTx = LedgerTransaction(
      id: 'tx-coffee-1',
      txType: TransactionType.withdrawal,
      occurredAt: txDate,
      description: 'Morning Coffee',
      note: 'Oat milk latte before sync',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: txDate,
      entries: [
        LedgerEntry(
          id: 'le-coffee',
          transactionId: 'tx-coffee-1',
          accountId: 'acc-bca',
          categoryId: 'cat-coffee',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -48000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
      ],
    );
    final buyTx = LedgerTransaction(
      id: 'tx-buy-1',
      txType: TransactionType.assetBuy,
      occurredAt: txDate,
      description: 'Buy BBCA',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: txDate,
      entries: [
        LedgerEntry(
          id: 'le-buy-cash',
          transactionId: 'tx-buy-1',
          accountId: 'acc-rdn',
          categoryId: 'cat-stocks',
          entryRole: LedgerEntryRole.assetBuyCash,
          amountMinor: -1000000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
        LedgerEntry(
          id: 'le-buy-fee',
          transactionId: 'tx-buy-1',
          accountId: 'acc-rdn',
          categoryId: 'cat-stocks',
          entryRole: LedgerEntryRole.assetBuyFee,
          amountMinor: -15000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
      ],
    );

    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value([coffeeTx, buyTx]));
    when(() => mockLedgerRepo.getTradeDetailByTransactionId('tx-buy-1'))
        .thenAnswer(
      (_) async => Success((
        accountId: 'acc-rdn',
        categoryId: 'cat-stocks',
        assetId: 'asset-bbca',
        units: Decimal.fromInt(100),
        unitPrice: Decimal.fromInt(10000),
        grossAmountMinor: 1000000,
        feeMinor: 15000,
      )),
    );
    when(() => mockLedgerRepo.deleteTransaction('tx-buy-1'))
        .thenAnswer((_) async => const Success(null));
    when(() => mockInvRepo.watchAllAssets())
        .thenAnswer((_) => Stream.value([bbca]));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
          accountsWithBalancesProvider
              .overrideWith((_) => Stream.value([bca, rdn])),
          allCategoriesProvider
              .overrideWith((_) => Stream.value([coffeeCat, stocksCat])),
          historyTimeframeProvider.overrideWith((_) => HistoryTimeframe.all),
          historyTypeFilterProvider.overrideWith((_) => HistoryTypeFilter.all),
          historyCategoryFilterProvider.overrideWith((_) => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const TransactionsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Morning Coffee -> opens Entry Detail screen.
    await tester.tap(find.text('Morning Coffee'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionDetailScreen), findsOneWidget);
    expect(find.text('Entry Detail'), findsOneWidget);
    expect(find.text('Daily Ledger'), findsOneWidget);
    expect(find.text('Oat milk latte before sync'), findsOneWidget);
    expect(find.text('From Account (Credit)'), findsOneWidget);
    expect(find.text('To Category (Debit)'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
    expect(find.text('Record History'), findsOneWidget);

    // Tap Buy BBCA -> opens Investment Entry Detail with Fee / Tax breakdown.
    await tester.tap(find.text('Buy BBCA'));
    await tester.pumpAndSettle();
    expect(find.text('Investment Ledger'), findsOneWidget);
    expect(find.text('BBCA · Bank Central Asia'), findsOneWidget);
    expect(find.text('Fee / Tax'), findsOneWidget);
    expect(find.text('IDR 15,000'), findsOneWidget);
    expect(find.text('Units & Price'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Delete Entry'), 200);
    await tester.tap(find.text('Delete Entry'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Transaction?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    verify(() => mockLedgerRepo.deleteTransaction('tx-buy-1')).called(1);
    expect(find.text('Record History'), findsOneWidget);
  });

  testWidgets(
      'TransactionDetailScreen hides category allocation on direct inflow, compacts deep category paths, and redirects on category tap',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final now = DateTime.now();
    final txDate = DateTime.utc(now.year, now.month, 8, 10, 0);

    final bca = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'Bank BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: txDate,
        updatedAt: txDate,
      ),
      cashBalanceMinor: 5000000,
    );

    final living = Category(
      id: 'cat-living',
      name: 'Living',
      categoryType: CategoryType.expense,
      createdAt: txDate,
      updatedAt: txDate,
    );
    final utilities = Category(
      id: 'cat-util',
      parentId: 'cat-living',
      name: 'Utilities',
      categoryType: CategoryType.expense,
      depth: 1,
      createdAt: txDate,
      updatedAt: txDate,
    );
    final internet = Category(
      id: 'cat-net',
      parentId: 'cat-util',
      name: 'Internet',
      categoryType: CategoryType.expense,
      depth: 2,
      createdAt: txDate,
      updatedAt: txDate,
    );
    final fiber = Category(
      id: 'cat-fiber',
      parentId: 'cat-net',
      name: 'Home Fiber',
      categoryType: CategoryType.expense,
      depth: 3,
      createdAt: txDate,
      updatedAt: txDate,
    );
    final fiberRollup = CategoryRollup(
      category: fiber,
      baseCurrency: 'IDR',
      uninvestedCashMinor: -350000,
      uninvestedCashByCurrency: const {'IDR': -350000},
      totalInvestedMinor: 0,
      currentPortfolioValueMinor: 0,
      unrealizedPlMinor: 0,
      unrealizedPlPercent: Decimal.zero,
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
      spentThisMonthMinor: 350000,
    );

    final depositTx = LedgerTransaction(
      id: 'tx-inflow',
      txType: TransactionType.deposit,
      occurredAt: txDate,
      description: 'Monthly Salary',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: txDate,
      entries: [
        LedgerEntry(
          id: 'le-inflow',
          transactionId: 'tx-inflow',
          accountId: 'acc-bca',
          categoryId: null,
          entryRole: LedgerEntryRole.inflow,
          amountMinor: 10000000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
      ],
    );

    final fiberTx = LedgerTransaction(
      id: 'tx-fiber',
      txType: TransactionType.withdrawal,
      occurredAt: txDate,
      description: 'Biznet Bill',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: txDate,
      entries: [
        LedgerEntry(
          id: 'le-fiber',
          transactionId: 'tx-fiber',
          accountId: 'acc-bca',
          categoryId: 'cat-fiber',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -350000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
      ],
    );

    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value(const <LedgerTransaction>[]));

    final overrides = [
      ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
      baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
      allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
      accountsWithBalancesProvider.overrideWith((_) => Stream.value([bca])),
      allCategoriesProvider.overrideWith(
        (_) => Stream.value([living, utilities, internet, fiber]),
      ),
      categoryRollupFamily('cat-fiber')
          .overrideWith((_) => Stream.value(fiberRollup)),
      childCategoryRollupsFamily('cat-fiber')
          .overrideWith((_) => Stream.value(const [])),
      holdingsInSubtreeFamily('cat-fiber')
          .overrideWith((_) => Stream.value(const [])),
      historyTimeframeProvider.overrideWith((_) => HistoryTimeframe.all),
      historyTypeFilterProvider.overrideWith((_) => HistoryTypeFilter.all),
      historyCategoryFilterProvider.overrideWith((_) => null),
    ];

    // 1. Direct Inflow does not display Category Allocation / Uncategorized.
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: TransactionDetailScreen(transaction: depositTx),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Source'), findsOneWidget);
    expect(find.text('Direct Inflow'), findsOneWidget);
    expect(find.text('Destination Account'), findsOneWidget);
    expect(find.text('Category Allocation'), findsNothing);
    expect(find.text('Uncategorized'), findsNothing);

    // 2. Deeply nested Outflow compacts to root/.../parent/category & redirects on tap.
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: TransactionDetailScreen(transaction: fiberTx),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Living/.../Internet/Home Fiber'), findsOneWidget);
    await tester.tap(find.text('Living/.../Internet/Home Fiber'));
    await tester.pumpAndSettle();

    expect(find.byType(CategoryExplorerScreen), findsOneWidget);
    expect(find.text('Home Fiber'), findsWidgets);
  });

  testWidgets(
      'Move with transfer fee shows amount + fee in list & detail, hides ref/Posted, and full Edit updates category & fee',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.now();
    final txDate = DateTime.utc(now.year, now.month, 8, 12, 0);

    final bca = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'Bank BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: txDate,
        updatedAt: txDate,
      ),
      cashBalanceMinor: 5000000,
    );
    final jago = AccountWithBalance(
      account: Account(
        id: 'acc-jago',
        name: 'Bank Jago',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: txDate,
        updatedAt: txDate,
      ),
      cashBalanceMinor: 1000000,
    );
    final food = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      createdAt: txDate,
      updatedAt: txDate,
    );
    final transport = Category(
      id: 'cat-transport',
      name: 'Transport',
      categoryType: CategoryType.expense,
      createdAt: txDate,
      updatedAt: txDate,
    );

    final transferWithFee = LedgerTransaction(
      id: '9e2c1baaa-1234',
      txType: TransactionType.accountTransfer,
      occurredAt: txDate,
      description: 'Top up Jago',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: txDate,
      entries: [
        LedgerEntry(
          id: 'le-trf-out',
          transactionId: '9e2c1baaa-1234',
          accountId: 'acc-bca',
          entryRole: LedgerEntryRole.transferOut,
          amountMinor: -100000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
        LedgerEntry(
          id: 'le-trf-in',
          transactionId: '9e2c1baaa-1234',
          accountId: 'acc-jago',
          entryRole: LedgerEntryRole.transferIn,
          amountMinor: 100000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
        LedgerEntry(
          id: 'le-trf-fee',
          transactionId: '9e2c1baaa-1234',
          accountId: 'acc-bca',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -6500,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          memo: 'Transfer fee',
          createdAt: txDate,
        ),
      ],
    );

    final outflowTx = LedgerTransaction(
      id: 'tx-out-1',
      txType: TransactionType.withdrawal,
      occurredAt: txDate,
      description: 'Nasi Padang',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: txDate,
      entries: [
        LedgerEntry(
          id: 'le-out-1',
          transactionId: 'tx-out-1',
          accountId: 'acc-bca',
          categoryId: 'cat-food',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -45000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: txDate,
        ),
      ],
    );

    UpdateTransactionCommand? capturedUpdate;
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value([transferWithFee, outflowTx]));
    when(() => mockLedgerRepo.getAccountCashBalanceMinor(any()))
        .thenAnswer((_) async => const Success(5000000));
    when(() => mockLedgerRepo.updateTransaction(any())).thenAnswer((inv) async {
      capturedUpdate = inv.positionalArguments.first as UpdateTransactionCommand;
      return Success(outflowTx);
    });
    when(() => mockInvRepo.watchAllAssets())
        .thenAnswer((_) => Stream.value(const []));

    // 1) LedgerTransactionTile shows transfer amount + fee (106.500) & Fee label.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
          accountsWithBalancesProvider
              .overrideWith((_) => Stream.value([bca, jago])),
          allCategoriesProvider
              .overrideWith((_) => Stream.value([food, transport])),
          frequentExpenseCategoriesProvider
              .overrideWith((_) => Stream.value([food])),
          historyTimeframeProvider.overrideWith((_) => HistoryTimeframe.all),
          historyTypeFilterProvider.overrideWith((_) => HistoryTypeFilter.all),
          historyCategoryFilterProvider.overrideWith((_) => null),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const TransactionsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('IDR 106,500'), findsOneWidget);
    expect(find.text('Fee: IDR 6,500'), findsOneWidget);

    // 2) Tapping Transfer shows Transfer Fee & Total Debited and NO ref hex or Posted.
    await tester.tap(find.text('Top up Jago'));
    await tester.pumpAndSettle();

    expect(find.text('#9E2C1BAA'), findsNothing);
    expect(find.text('Posted'), findsNothing);
    expect(find.text('Transfer Fee'), findsOneWidget);
    expect(find.text('-IDR 6,500'), findsOneWidget);
    expect(find.text('Total Debited'), findsOneWidget);
    expect(find.text('-IDR 106,500'), findsOneWidget);

    // Tapping Edit on Move opens FastTransactionSheet with HeroMoneyInputField + all fields.
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.byType(FastTransactionSheet), findsOneWidget);
    expect(find.byType(HeroMoneyInputField), findsOneWidget);
    expect(find.text('Edit Record'), findsOneWidget);
    expect(find.text('Type: Move'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Back to History & open Outflow Detail -> full Edit lets user change category & account!
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nasi Padang'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Type: Outflow'), findsOneWidget);
    expect(find.byType(HeroMoneyInputField), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      '52000',
    );
    await tester.tap(find.byType(CategoryPickerField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transport').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Save Changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(capturedUpdate, isA<UpdateWithdrawalCommand>());
    final upd = capturedUpdate! as UpdateWithdrawalCommand;
    expect(upd.transactionId, 'tx-out-1');
    expect(upd.lines.single.categoryId, 'cat-transport');
    expect(upd.lines.single.amountMinor, 52000);
  });

  testWidgets(
      'FastTransactionSheet and pushed screens adapt bottom inset for Android nav bar and keyboard',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 4, 10, 12);

    final wallet = AccountWithBalance(
      account: Account(
        id: 'acc-wallet',
        name: 'Wallet',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 500000,
    );
    final food = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final tx = LedgerTransaction(
      id: 'tx-nav-1',
      txType: TransactionType.withdrawal,
      occurredAt: now,
      description: 'Lunch',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: now,
      entries: [
        LedgerEntry(
          id: 'le-nav-1',
          transactionId: 'tx-nav-1',
          accountId: 'acc-wallet',
          categoryId: 'cat-food',
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -25000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
        ),
      ],
    );

    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value(const []));
    when(() => mockInvRepo.watchAllAssets())
        .thenAnswer((_) => Stream.value(const []));

    final overrides = [
      ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
      investmentRepositoryProvider.overrideWithValue(mockInvRepo),
      baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
      allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
      accountsWithBalancesProvider.overrideWith((_) => Stream.value([wallet])),
      allCategoriesProvider.overrideWith((_) => Stream.value([food])),
      frequentExpenseCategoriesProvider
          .overrideWith((_) => Stream.value([food])),
      activeWorkspaceProvider.overrideWith((_) => AppWorkspace.dailyExpenses),
    ];

    const screenSize = Size(390, 844);
    const navBarHeight = 48.0;
    tester.view.physicalSize = screenSize;
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewPadding = const FakeViewPadding(
      top: 24,
      bottom: navBarHeight,
    );
    tester.view.padding = const FakeViewPadding(
      top: 24,
      bottom: navBarHeight,
    );
    addTearDown(tester.view.reset);

    // 1) Record form modal clears Android 3-button nav bar (48dp bottom viewPadding).
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => Center(
                child: FilledButton(
                  onPressed: () => FastTransactionSheet.show(ctx),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Sheet'));
    await tester.pumpAndSettle();

    // Verify FastTransactionSheet reserves 48 + AppSpacing.lg = 64px at bottom.
    final sheetPadding = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(FastTransactionSheet),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(
      (sheetPadding.padding as EdgeInsets).bottom,
      navBarHeight + 16.0,
    );

    final submitFinder = find.widgetWithText(FilledButton, 'Record Outflow');
    await tester.ensureVisible(submitFinder);
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(submitFinder).dy,
      lessThanOrEqualTo(screenSize.height - navBarHeight),
    );

    // When software keyboard opens (300px), bottom inset clears keyboard without
    // double-counting the 48dp Android nav bar.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 0);
    await tester.pumpAndSettle();
    final sheetPaddingKb = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(FastTransactionSheet),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(
      (sheetPaddingKb.padding as EdgeInsets).bottom,
      300.0 + 16.0,
    );

    // Reset keyboard & close sheet cleanly before testing pushed route.
    tester.view.viewInsets = FakeViewPadding.zero;
    tester.view.padding = const FakeViewPadding(
      top: 24,
      bottom: navBarHeight,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // 2) TransactionDetailScreen Delete Entry button clears 48dp Android nav bar.
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          key: const ValueKey('detail-app'),
          theme: AppTheme.light(),
          home: TransactionDetailScreen(transaction: tx),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final deleteFinder = find.text('Delete Entry');
    await tester.scrollUntilVisible(
      deleteFinder,
      200,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getBottomLeft(deleteFinder).dy,
      lessThanOrEqualTo(screenSize.height - navBarHeight),
    );
  });

  testWidgets(
      'Recurring Workflows: Overview due banner confirms & updates % step amounts, and Builder creates weekly/monthly rule',
      (tester) async {
    final mockSync = _MockSyncService();
    final mockLedgerRepo = _MockLedgerRepository();
    final mockCategoryRepo = _MockCategoryRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final mockDailyAnalytics = _MockDailyAnalyticsRepository();
    final mockInvAnalytics = _MockInvestmentAnalyticsRepository();
    final mockMarketCache = _MockMarketCacheRepository();
    when(
      () => mockMarketCache.getSetting(
        any(),
        defaultValue: any(named: 'defaultValue'),
      ),
    ).thenAnswer((_) async => const Success(''));
    final mockRecurringRepo = _MockRecurringRepository();

    final now = DateTime.now();
    final dueUtc = DateTime.utc(now.year, now.month, now.day);
    final monthStart = DateTime.utc(now.year, now.month, 1);

    final bca = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'Bank BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 5000000,
    );
    final jago = AccountWithBalance(
      account: Account(
        id: 'acc-jago',
        name: 'Bank Jago',
        accountType: AccountType.daily,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 1000000,
    );
    final food = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );

    final dueRule = RecurringWorkflow(
      id: 'wf-payday',
      title: 'Payday Split Batch',
      isActive: true,
      frequency: RecurrenceFrequency.monthly,
      intervalCount: 1,
      weekdays: const [],
      dayOfMonth: now.day,
      startDate: dueUtc,
      executionBehavior: ExecutionBehavior.askConfirmation,
      nextRunAt: dueUtc,
      createdAt: dueUtc,
      updatedAt: dueUtc,
      steps: const [
        RecurringWorkflowStep(
          id: 'step-1',
          workflowId: 'wf-payday',
          sortOrder: 0,
          stepType: WorkflowStepType.deposit,
          amountMode: StepAmountMode.fixed,
          amountMinor: 10000000,
          accountId: 'acc-bca',
        ),
        RecurringWorkflowStep(
          id: 'step-2',
          workflowId: 'wf-payday',
          sortOrder: 1,
          stepType: WorkflowStepType.accountTransfer,
          amountMode: StepAmountMode.fixed,
          amountMinor: 2000000,
          accountId: 'acc-bca',
          toAccountId: 'acc-jago',
        ),
      ],
    );

    Map<String, WorkflowStepExecutionOverride>? capturedOverrides;
    when(() => mockSync.latestSummary)
        .thenReturn(const MarketSyncSummary(state: MarketSyncState.completed));
    when(() => mockSync.statusStream).thenAnswer((_) => const Stream.empty());
    when(() => mockSync.syncIfStale(force: any(named: 'force')))
        .thenAnswer((_) async => const MarketSyncSummary(state: MarketSyncState.completed));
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
          monthlyOutflowMinor: 0,
          availableDailyCashMinor: 6000000,
        ),
      ),
    );
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        accountId: any(named: 'accountId'),
        categoryId: any(named: 'categoryId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value(const []));
    when(() => mockRecurringRepo.watchWorkflows())
        .thenAnswer((_) => Stream.value([dueRule]));
    when(
      () => mockRecurringRepo.executeWorkflowNow(
        workflowId: 'wf-payday',
        occurrenceDateUtc: dueUtc,
        overrides: any(named: 'overrides'),
        advanceSchedule: true,
      ),
    ).thenAnswer((inv) async {
      capturedOverrides = inv.namedArguments[#overrides]
          as Map<String, WorkflowStepExecutionOverride>?;
      return const Success([]);
    });

    final overrides = [
      priceSyncServiceProvider.overrideWithValue(mockSync),
      ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
      categoryRepositoryProvider.overrideWithValue(mockCategoryRepo),
      investmentRepositoryProvider.overrideWithValue(mockInvRepo),
      dailyAnalyticsRepositoryProvider.overrideWithValue(mockDailyAnalytics),
      investmentAnalyticsRepositoryProvider.overrideWithValue(mockInvAnalytics),
      marketCacheRepositoryProvider.overrideWithValue(mockMarketCache),
      recurringRepositoryProvider.overrideWithValue(mockRecurringRepo),
      baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
      allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
      accountsWithBalancesProvider
          .overrideWith((_) => Stream.value([bca, jago])),
      allCategoriesProvider.overrideWith((_) => Stream.value([food])),
      allAssetsProvider.overrideWith((_) => Stream.value(const [])),
      rootCategoryRollupsProvider.overrideWith((_) => Stream.value(const [])),
      splitTemplatesProvider.overrideWith((_) => Stream.value(const [])),
    ];

    // 1) Overview displays 1 Due banner & tapping opens PendingDueConfirmationSheet.
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 Due'), findsOneWidget);
    expect(find.text('Payday Split Batch'), findsOneWidget);

    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.byType(PendingDueConfirmationSheet), findsOneWidget);

    // Changing Step 1 from 10,000,000 -> 15,000,000 leaves Step 2 independent at 2,000,000!
    await tester.enterText(
      find.byType(TextField).first,
      '15000000',
    );
    await tester.pumpAndSettle();
    expect(find.text('15,000,000'), findsOneWidget);
    expect(find.text('2,000,000'), findsOneWidget);

    await tester.tap(find.text('Approve & Post All Steps'));
    await tester.pumpAndSettle();
    expect(capturedOverrides?['step-1']?.amountMinor, 15000000);
    expect(capturedOverrides?['step-2']?.amountMinor, 2000000);

    // 2) Tapping Recurring header icon opens RecurringWorkflowsScreen -> Builder.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.event_repeat_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(RecurringWorkflowsScreen), findsOneWidget);
    expect(find.text('Schedule Recurring Record'), findsOneWidget);

    await tester.tap(find.text('Schedule Recurring Record'));
    await tester.pumpAndSettle();
    expect(find.byType(RecurringBuilderScreen), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('Yearly'), findsOneWidget);
    expect(find.text('1st of month'), findsNothing);
    expect(find.text('25th of month'), findsNothing);
    expect(find.text('Last day of month'), findsNothing);

    final builderScroll = find
        .descendant(
          of: find.byType(RecurringBuilderScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Add Action Step'),
      200,
      scrollable: builderScroll,
    );
    await tester.tap(find.text('Add Action Step'));
    await tester.pumpAndSettle();
    expect(find.text('Category Reallocation'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Deposit'),
      150,
      scrollable: builderScroll,
    );
    await tester.ensureVisible(find.text('Deposit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deposit'));
    await tester.pumpAndSettle();
    expect(find.text('Destination Account'), findsOneWidget);
    expect(find.text('Source Note (e.g. Salary / Bonus)'), findsOneWidget);
    expect(find.text('Category Bucket (Optional)'), findsNothing);
    expect(find.text('% of Step 1 Deposit'), findsNothing);
  });

  testWidgets(
      'Dashboard & Recurring screen render clock tamper warning banner when active',
      (tester) async {
    final mockSync = _MockSyncService();
    final mockLedgerRepo = _MockLedgerRepository();
    final mockCategoryRepo = _MockCategoryRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final mockDailyAnalytics = _MockDailyAnalyticsRepository();
    final mockInvAnalytics = _MockInvestmentAnalyticsRepository();
    final mockMarketCache = _MockMarketCacheRepository();
    when(
      () => mockMarketCache.getSetting(
        any(),
        defaultValue: any(named: 'defaultValue'),
      ),
    ).thenAnswer((_) async => const Success(''));
    final mockRecurringRepo = _MockRecurringRepository();

    final now = DateTime.now();
    final monthStart = DateTime.utc(now.year, now.month, 1);

    when(() => mockSync.latestSummary)
        .thenReturn(const MarketSyncSummary(state: MarketSyncState.completed));
    when(() => mockSync.statusStream).thenAnswer((_) => const Stream.empty());
    when(() => mockSync.syncIfStale(force: any(named: 'force'))).thenAnswer(
      (_) async => const MarketSyncSummary(state: MarketSyncState.completed),
    );
    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        categoryId: any(named: 'categoryId'),
        accountId: any(named: 'accountId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value(const []));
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
          monthlyOutflowMinor: 0,
          availableDailyCashMinor: 0,
        ),
      ),
    );
    when(() => mockRecurringRepo.watchWorkflows())
        .thenAnswer((_) => Stream.value(const []));

    const tamperMsg =
        'Manual device date/time jump detected while offline. Restore automatic date & time or reconnect briefly.';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          priceSyncServiceProvider.overrideWithValue(mockSync),
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          categoryRepositoryProvider.overrideWithValue(mockCategoryRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          dailyAnalyticsRepositoryProvider.overrideWithValue(mockDailyAnalytics),
          investmentAnalyticsRepositoryProvider
              .overrideWithValue(mockInvAnalytics),
          marketCacheRepositoryProvider.overrideWithValue(mockMarketCache),
          marketApiKeyStoreProvider.overrideWithValue(_FakeMarketApiKeyStore()),
          recurringRepositoryProvider.overrideWithValue(mockRecurringRepo),
          clockTamperWarningProvider.overrideWith((_) => tamperMsg),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
          accountsWithBalancesProvider.overrideWith((_) => Stream.value(const [])),
          allCategoriesProvider.overrideWith((_) => Stream.value(const [])),
          allAssetsProvider.overrideWith((_) => Stream.value(const [])),
          rootCategoryRollupsProvider.overrideWith((_) => Stream.value(const [])),
          splitTemplatesProvider.overrideWith((_) => Stream.value(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const HomeShell(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clock Alert'), findsOneWidget);
    expect(find.text('Recurring auto-post paused'), findsOneWidget);
    expect(find.text(tamperMsg), findsOneWidget);

    await tester.tap(find.byIcon(Icons.event_repeat_outlined));
    await tester.pumpAndSettle();

    expect(find.byType(RecurringWorkflowsScreen), findsOneWidget);
    expect(find.text('Clock Alert'), findsOneWidget);
    expect(find.text('Recurring auto-post paused'), findsOneWidget);
  });

  testWidgets(
      'RecurringWorkflowsScreen search input filters workflows by name and clear restores all',
      (tester) async {
    final mockSync = _MockSyncService();
    final mockLedgerRepo = _MockLedgerRepository();
    final mockCategoryRepo = _MockCategoryRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final mockRecurringRepo = _MockRecurringRepository();

    final bca = AccountWithBalance(
      account: Account(
        id: 'acc-bca',
        name: 'Bank BCA',
        accountType: AccountType.daily,
        currency: 'IDR',
        sortOrder: 0,
        createdAt: DateTime.utc(2026, 12, 1),
        updatedAt: DateTime.utc(2026, 12, 1),
      ),
      cashBalanceMinor: 5000000,
      investedAssetsMinor: 0,
    );

    final netflix = RecurringWorkflow(
      id: 'wf-netflix',
      title: 'Netflix Family',
      frequency: RecurrenceFrequency.monthly,
      intervalCount: 1,
      weekdays: const [],
      dayOfMonth: 15,
      startDate: DateTime.utc(2026, 12, 15),
      nextRunAt: DateTime.utc(2026, 12, 15),
      executionBehavior: ExecutionBehavior.autoPostSilently,
      isActive: true,
      createdAt: DateTime.utc(2026, 12, 2),
      updatedAt: DateTime.utc(2026, 12, 2),
      steps: const [
        RecurringWorkflowStep(
          id: 'step-n',
          workflowId: 'wf-netflix',
          sortOrder: 0,
          stepType: WorkflowStepType.withdrawal,
          amountMode: StepAmountMode.fixed,
          amountMinor: 186000,
          accountId: 'acc-bca',
        ),
      ],
    );

    final payday = RecurringWorkflow(
      id: 'wf-payday',
      title: 'Payday Split',
      frequency: RecurrenceFrequency.monthly,
      intervalCount: 1,
      weekdays: const [],
      dayOfMonth: 25,
      startDate: DateTime.utc(2026, 12, 25),
      nextRunAt: DateTime.utc(2026, 12, 25),
      executionBehavior: ExecutionBehavior.askConfirmation,
      isActive: false,
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
      steps: const [
        RecurringWorkflowStep(
          id: 'step-p',
          workflowId: 'wf-payday',
          sortOrder: 0,
          stepType: WorkflowStepType.deposit,
          amountMode: StepAmountMode.fixed,
          amountMinor: 10000000,
          accountId: 'acc-bca',
        ),
      ],
    );

    when(() => mockRecurringRepo.watchWorkflows())
        .thenAnswer((_) => Stream.value([netflix, payday]));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          priceSyncServiceProvider.overrideWithValue(mockSync),
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          categoryRepositoryProvider.overrideWithValue(mockCategoryRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          recurringRepositoryProvider.overrideWithValue(mockRecurringRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
          accountsWithBalancesProvider.overrideWith((_) => Stream.value([bca])),
          allCategoriesProvider.overrideWith((_) => Stream.value(const [])),
          allAssetsProvider.overrideWith((_) => Stream.value(const [])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const RecurringWorkflowsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Netflix Family'), findsOneWidget);
    expect(find.text('Payday Split'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search recurring records...'),
      'netflix',
    );
    await tester.pumpAndSettle();

    expect(find.text('Netflix Family'), findsOneWidget);
    expect(find.text('Payday Split'), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(find.text('Netflix Family'), findsOneWidget);
    expect(find.text('Payday Split'), findsOneWidget);
  });

  testWidgets(
      'CategoryExplorerScreen renders Stockbit-style Scoped Holdings grouped by account with Total Portfolio Value = Market Value and Invested label',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockCategoryRepo = _MockCategoryRepository();
    final mockInvRepo = _MockInvestmentRepository();

    final now = DateTime.utc(2026, 12, 10);
    final idxCat = Category(
      id: 'cat-idx',
      parentId: null,
      name: 'IDX Stocks',
      categoryType: CategoryType.investment,
      depth: 0,
      sortOrder: 0,
      createdAt: now,
      updatedAt: now,
    );

    final idxRollup = CategoryRollup(
      category: idxCat,
      baseCurrency: 'IDR',
      uninvestedCashMinor: 500000,
      uninvestedCashByCurrency: const {'IDR': 500000},
      totalInvestedMinor: 2000000,
      currentPortfolioValueMinor: 2500000,
      unrealizedPlMinor: 500000,
      unrealizedPlPercent: Decimal.fromInt(25),
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
    );

    final stockbitHolding = AssetHoldingSummary(
      position: AssetPosition(
        id: 'pos-1',
        accountId: 'acc-stockbit',
        categoryId: 'cat-idx',
        assetId: 'asset-aadi',
        unitsHeld: Decimal.fromInt(100),
        totalCostBasisMinor: 1000000,
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        currency: 'IDR',
        updatedAt: now,
      ),
      asset: Asset(
        id: 'asset-aadi',
        ticker: 'AADI',
        name: 'Adaro Minerals',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        priceSource: PriceSource.yahoo,
        lastPrice: Decimal.fromInt(12500),
        createdAt: now,
        updatedAt: now,
      ),
      accountName: 'Stockbit RDN',
      categoryName: 'IDX Stocks',
      uninvestedCashMinor: 300000,
      averageCostPerUnit: Decimal.fromInt(10000),
      currentMarketValueMinor: 1250000,
      unrealizedPlMinor: 250000,
      unrealizedPlPercent: Decimal.fromInt(25),
      baseCurrency: 'IDR',
      currentMarketValueBaseMinor: 1250000,
      totalCostBasisBaseMinor: 1000000,
      unrealizedPlBaseMinor: 250000,
      realizedPlBaseMinor: 0,
      totalDividendsBaseMinor: 0,
      principalInvestedMinor: 1000000,
      principalInvestedBaseMinor: 1000000,
    );

    final bcaSekHolding = AssetHoldingSummary(
      position: AssetPosition(
        id: 'pos-2',
        accountId: 'acc-bcasek',
        categoryId: 'cat-idx',
        assetId: 'asset-adro',
        unitsHeld: Decimal.fromInt(100),
        totalCostBasisMinor: 1000000,
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        currency: 'IDR',
        updatedAt: now,
      ),
      asset: Asset(
        id: 'asset-adro',
        ticker: 'ADRO',
        name: 'Alamtri Resources',
        assetClass: AssetClass.stock,
        currency: 'IDR',
        priceSource: PriceSource.yahoo,
        lastPrice: Decimal.fromInt(12500),
        createdAt: now,
        updatedAt: now,
      ),
      accountName: 'BCA Sekuritas',
      categoryName: 'IDX Stocks',
      uninvestedCashMinor: 200000,
      averageCostPerUnit: Decimal.fromInt(10000),
      currentMarketValueMinor: 1250000,
      unrealizedPlMinor: 250000,
      unrealizedPlPercent: Decimal.fromInt(25),
      baseCurrency: 'IDR',
      currentMarketValueBaseMinor: 1250000,
      totalCostBasisBaseMinor: 1000000,
      unrealizedPlBaseMinor: 250000,
      realizedPlBaseMinor: 0,
      totalDividendsBaseMinor: 0,
      principalInvestedMinor: 1000000,
      principalInvestedBaseMinor: 1000000,
    );

    when(
      () => mockLedgerRepo.watchTransactions(
        from: any(named: 'from'),
        to: any(named: 'to'),
        categoryId: any(named: 'categoryId'),
        accountId: any(named: 'accountId'),
        types: any(named: 'types'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) => Stream.value(const []));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          categoryRepositoryProvider.overrideWithValue(mockCategoryRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const [])),
          accountsWithBalancesProvider.overrideWith((_) => Stream.value(const [])),
          allCategoriesProvider.overrideWith((_) => Stream.value([idxCat])),
          categoryRollupFamily('cat-idx')
              .overrideWith((_) => Stream.value(idxRollup)),
          childCategoryRollupsFamily('cat-idx')
              .overrideWith((_) => Stream.value(const [])),
          holdingsInSubtreeFamily('cat-idx').overrideWith(
            (_) => Stream.value([stockbitHolding, bcaSekHolding]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CategoryExplorerScreen(categoryId: 'cat-idx'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOTAL PORTFOLIO VALUE'), findsOneWidget);
    expect(find.text('TOTAL FOLDER VALUE'), findsNothing);
    expect(find.text('IDR 2,500,000'), findsOneWidget);
    expect(find.text('Invested'), findsNWidgets(3)); // header stat + 2 account sections
    expect(find.text('Cost Basis'), findsNothing);

    // Separate sections for each account + Stockbit column headers
    expect(find.text('Stockbit RDN'), findsOneWidget);
    expect(find.text('BCA Sekuritas'), findsOneWidget);
    expect(find.text('Code'), findsNWidgets(2));
    expect(find.text('Avg Price'), findsNWidgets(2));
    expect(find.text('Current Price'), findsNWidgets(2));
    expect(find.text('Gain'), findsNWidgets(2));
    expect(find.text('AADI'), findsOneWidget);
    expect(find.text('ADRO'), findsOneWidget);
  });

  testWidgets(
      'InvestmentTradeFormSection rejects duplicate asset code on + New Asset and edits existing asset description',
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
    final existingBbca = Asset(
      id: 'asset-bbca',
      ticker: 'BBCA',
      name: 'Bank BCA',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.fromInt(9500),
      createdAt: now,
      updatedAt: now,
    );
    final updatedBbca = Asset(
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
        .thenAnswer((_) async => const Success(50000000));
    when(
      () => mockInvRepo.updateAsset(
        assetId: 'asset-bbca',
        ticker: 'BBCA',
        name: 'Bank Central Asia',
      ),
    ).thenAnswer((_) async => Success(updatedBbca));

    String? errorMsg;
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
                assets: [existingBbca],
                onSubmitted: () {},
                onError: (msg) => errorMsg = msg,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1) Edit existing selected asset description via pencil icon.
    await tester.tap(find.byTooltip('Edit asset name & code'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Asset'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name / Description'),
      'Bank Central Asia',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(
      () => mockInvRepo.updateAsset(
        assetId: 'asset-bbca',
        ticker: 'BBCA',
        name: 'Bank Central Asia',
      ),
    ).called(1);
    expect(find.text('Edit Asset'), findsNothing);

    // 2) Switch to + New Asset and enter duplicate ticker BBCA -> inline error + submit error.
    await tester.tap(find.byType(AssetPickerField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ New Asset (enter code & name)').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
      'bbca',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name'),
      'Bank Central Asia',
    );
    await tester.pumpAndSettle();
    expect(find.text('Already inputted (Bank BCA)'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Units / Shares'),
      '10',
    );
    await tester.enterText(find.byType(HeroMoneyInputField), '9500');
    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.tap(find.text('Record Buy Order'));
    await tester.pumpAndSettle();

    expect(
      errorMsg,
      contains('Asset "BBCA" (Bank BCA) is already inputted'),
    );
    verifyNever(() => mockLedgerRepo.recordAssetBuy(any()));
  });

  testWidgets(
      'Investment category card vertically centers folder icon and name alongside value and P/L badge',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockCategoryRepo = _MockCategoryRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 16);

    final invCat = Category(
      id: 'cat-idx',
      name: 'IDX Blue Chips',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final invRollup = CategoryRollup(
      category: invCat,
      baseCurrency: 'IDR',
      uninvestedCashMinor: 1000000,
      uninvestedCashByCurrency: const {'IDR': 1000000},
      totalInvestedMinor: 5000000,
      currentPortfolioValueMinor: 5500000,
      spentThisMonthMinor: 0,
      effectiveMonthlyBudgetCapMinor: null,
      unrealizedPlMinor: 500000,
      unrealizedPlPercent: Decimal.parse('12.5'),
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          categoryRepositoryProvider.overrideWithValue(mockCategoryRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          activeWorkspaceProvider.overrideWith((_) => AppWorkspace.investments),
          rootCategoryRollupsProvider
              .overrideWith((_) => Stream.value([invRollup])),
          dailyCashFlowPeriodFamily(
            (monthStart: DateTime.utc(2026, 12, 1), accountId: null),
          ).overrideWith(
            (_) => Stream.value(
              DailyCashFlowSummary(
                baseCurrency: 'IDR',
                monthStart: DateTime.utc(2026, 12, 1),
                carriedOverMinor: 0,
                monthlyInflowMinor: 0,
                monthlyOutflowMinor: 0,
                availableDailyCashMinor: 0,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CategoryExplorerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final iconCenterY = tester.getCenter(find.byIcon(Icons.folder_outlined)).dy;
    final nameCenterY = tester.getCenter(find.text('IDX Blue Chips')).dy;
    final valueCenterY = tester.getCenter(find.text('IDR 5,500,000').last).dy;
    final plCenterY = tester.getCenter(find.text('+12.5%').last).dy;
    expect(find.text('IDR 6,500,000'), findsNothing);
    final rightMidY = (valueCenterY + plCenterY) / 2;

    expect((iconCenterY - rightMidY).abs(), lessThan(2.5));
    expect((nameCenterY - rightMidY).abs(), lessThan(2.5));
    expect(iconCenterY, greaterThan(valueCenterY));
    expect(iconCenterY, lessThan(plCenterY));
  });

  testWidgets(
      'RootCategoryBreakdownList shows native P/L or FX pending for open holdings and Cash only when uninvested',
      (tester) async {
    final now = DateTime.utc(2026, 12, 17);
    final nativePlCat = Category(
      id: 'cat-us',
      name: 'US Tech',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final mixedMissingCat = Category(
      id: 'cat-mix',
      name: 'Global Mix',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final cashOnlyCat = Category(
      id: 'cat-cash',
      name: 'Idle Bucket',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );

    final rollups = [
      CategoryRollup(
        category: nativePlCat,
        baseCurrency: 'IDR',
        uninvestedCashMinor: 0,
        uninvestedCashByCurrency: const {},
        totalInvestedMinor: 0,
        currentPortfolioValueMinor: 0,
        unrealizedPlMinor: 0,
        unrealizedPlPercent: Decimal.fromInt(15),
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        hasMissingFxRate: true,
        hasOpenPositions: true,
      ),
      CategoryRollup(
        category: mixedMissingCat,
        baseCurrency: 'IDR',
        uninvestedCashMinor: 0,
        uninvestedCashByCurrency: const {},
        totalInvestedMinor: 0,
        currentPortfolioValueMinor: 0,
        unrealizedPlMinor: 0,
        unrealizedPlPercent: Decimal.zero,
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        hasMissingFxRate: true,
        hasOpenPositions: true,
      ),
      CategoryRollup(
        category: cashOnlyCat,
        baseCurrency: 'IDR',
        uninvestedCashMinor: 250000,
        uninvestedCashByCurrency: const {'IDR': 250000},
        totalInvestedMinor: 0,
        currentPortfolioValueMinor: 0,
        unrealizedPlMinor: 0,
        unrealizedPlPercent: Decimal.zero,
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        hasMissingFxRate: false,
        hasOpenPositions: false,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: RootCategoryBreakdownList(
                rollups: rollups,
                onSelectCategory: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+15% P/L'), findsOneWidget);
    expect(find.text('FX pending'), findsOneWidget);
    expect(find.text('Cash: 250,000'), findsOneWidget);
  });

  testWidgets(
      'AppTabHeader places currency selector to the left of action and settings icons and lists expanded currencies',
      (tester) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AppTabHeader(
            title: 'Overview',
            baseCurrency: 'IDR',
            onSelectCurrency: (c) => picked = c,
            onOpenSettings: () {},
            actions: [
              AppHeaderIconButton(
                icon: Icons.event_repeat_outlined,
                tooltip: 'Scheduled Records',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final currencyLeft =
        tester.getTopLeft(find.byTooltip('Switch base currency')).dx;
    final actionLeft = tester.getTopLeft(find.byTooltip('Scheduled Records')).dx;
    final settingsLeft = tester.getTopLeft(find.byTooltip('Settings')).dx;

    expect(currencyLeft, lessThan(actionLeft));
    expect(actionLeft, lessThan(settingsLeft));

    await tester.tap(find.byTooltip('Switch base currency'));
    await tester.pumpAndSettle();

    expect(find.text('JPY'), findsOneWidget);
    expect(find.text('GBP'), findsOneWidget);
    await tester.tap(find.text('JPY'));
    await tester.pumpAndSettle();
    expect(picked, 'JPY');
  });

  testWidgets(
      'giant IDR numbers use FittedBox scaleDown cleanly at 360px width without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    const giantMinor = 125000000000000;
    final now = DateTime.utc(2026, 4, 1);
    final rollup = CategoryRollup(
      category: Category(
        id: 'cat_giant_inv',
        name: 'Long Term Equities Portfolio',
        categoryType: CategoryType.investment,
        createdAt: now,
        updatedAt: now,
      ),
      baseCurrency: 'IDR',
      uninvestedCashMinor: giantMinor,
      uninvestedCashByCurrency: const {'IDR': giantMinor},
      totalInvestedMinor: giantMinor,
      currentPortfolioValueMinor: giantMinor * 2,
      unrealizedPlMinor: giantMinor,
      unrealizedPlPercent: Decimal.parse('100.00'),
      realizedPlMinor: giantMinor,
      totalDividendsMinor: giantMinor,
      spentThisMonthMinor: giantMinor,
      effectiveMonthlyBudgetCapMinor: giantMinor * 2,
      hasOpenPositions: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const DailyCashHeroCard(
                    baseCurrency: 'IDR',
                    availableDailyCashMinor: giantMinor,
                    carriedOverMinor: giantMinor,
                    prevMonthShortName: 'Mar',
                    monthlyInflowMinor: giantMinor,
                    monthlyOutflowMinor: giantMinor,
                  ),
                  const SizedBox(height: 12),
                  InvestmentPortfolioHeroCard(
                    baseCurrency: 'IDR',
                    buyingPowerMinor: giantMinor,
                    marketValueMinor: giantMinor * 2,
                    investedCostBasisMinor: giantMinor,
                    totalPlMinor: giantMinor,
                    plPercent: Decimal.parse('100.00'),
                  ),
                  const SizedBox(height: 12),
                  CategoryRollupHeaderCard(rollup: rollup),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(FittedBox), findsWidgets);
    expect(find.textContaining('125'), findsWidgets);
  });

  testWidgets(
      'HeroMoneyInputField and DecimalInputField format separators by currency and reformat on currency change',
      (tester) async {
    final heroCtrl = TextEditingController();
    final feeCtrl = TextEditingController();
    addTearDown(() {
      heroCtrl.dispose();
      feeCtrl.dispose();
    });

    var activeCurrency = 'IDR';
    late StateSetter setHostState;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              setHostState = setState;
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    HeroMoneyInputField(
                      controller: heroCtrl,
                      currencyCode: activeCurrency,
                    ),
                    const SizedBox(height: 12),
                    DecimalInputField(
                      controller: feeCtrl,
                      currencyPrefix: activeCurrency,
                      label: 'Fee',
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '1000000');
    await tester.enterText(find.widgetWithText(TextField, 'Fee'), '25000');
    await tester.pumpAndSettle();

    expect(heroCtrl.text, '1,000,000');
    expect(feeCtrl.text, '25,000');

    setHostState(() => activeCurrency = 'USD');
    await tester.pumpAndSettle();

    expect(heroCtrl.text, '1,000,000');
    expect(feeCtrl.text, '25,000');

    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '5000.25');
    await tester.pumpAndSettle();
    expect(heroCtrl.text, '5,000.25');

    setHostState(() => activeCurrency = 'IDR');
    await tester.pumpAndSettle();
    expect(heroCtrl.text, '5,000');

    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      'Rp 1000000',
    );
    await tester.pumpAndSettle();
    expect(heroCtrl.text, '1,000,000');

    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      'hello',
    );
    await tester.pumpAndSettle();
    expect(heroCtrl.text, '');
  });

  testWidgets(
      'Plain DecimalInputField sanitizes letters and invalid text does not silently post 0 fee',
      (tester) async {
    final pctCtrl = TextEditingController();
    addTearDown(pctCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: DecimalInputField(
              controller: pctCtrl,
              currencyPrefix: '%',
              label: 'Brokerage Fee (%)',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Brokerage Fee (%)'),
      'word',
    );
    await tester.pumpAndSettle();
    expect(pctCtrl.text, '');

    await tester.enterText(
      find.widgetWithText(TextField, 'Brokerage Fee (%)'),
      'Rp 0.25',
    );
    await tester.pumpAndSettle();
    expect(pctCtrl.text, '0.25');
  });

  testWidgets(
      'AppTabHeader shows single hamburger workspace trigger with active label and renders WorkspaceDrawer options',
      (tester) async {
    var opened = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            drawer: WorkspaceDrawer(
              selectedWorkspace: AppWorkspace.dailyExpenses,
              onSelectWorkspace: (_) {},
            ),
            body: Builder(
              builder: (context) => AppTabHeader(
                title: 'Overview',
                baseCurrency: 'IDR',
                workspaceLabel: AppWorkspace.dailyExpenses.label,
                onOpenWorkspaceDrawer: () {
                  opened = true;
                  WorkspaceDrawerHost.open(context);
                },
                onSelectCurrency: (_) {},
                onOpenSettings: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Workspaces'), findsOneWidget);
    expect(find.text('Daily Expenses'), findsOneWidget);
    expect(find.text('Investments'), findsNothing);

    await tester.tap(find.byTooltip('Workspaces'));
    await tester.pumpAndSettle();
    expect(opened, isTrue);
    expect(find.byType(WorkspaceDrawer), findsOneWidget);
    expect(find.text('Investments'), findsOneWidget);
  });

  testWidgets(
      'InvestmentTradeFormSection Sell mode requires account, shows available sellable units per account, supports Max, and rejects oversell',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 17);

    final rdn = Account(
      id: 'acc-rdn',
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final sekuritas = Account(
      id: 'acc-sek',
      name: 'BCA Sekuritas',
      accountType: AccountType.investment,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final idxCat = Category(
      id: 'cat-idx',
      name: 'IDX Stocks',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final bbca = Asset(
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

    when(
      () => mockInvRepo.getPosition(
        accountId: 'acc-rdn',
        categoryId: 'cat-idx',
        assetId: 'asset-bbca',
      ),
    ).thenAnswer(
      (_) async => Success(
        AssetPosition(
          id: 'pos-1',
          accountId: 'acc-rdn',
          categoryId: 'cat-idx',
          assetId: 'asset-bbca',
          unitsHeld: Decimal.parse('125.5'),
          totalCostBasisMinor: 1000000,
          realizedPlMinor: 0,
          totalDividendsMinor: 0,
          currency: 'IDR',
          updatedAt: now,
        ),
      ),
    );
    when(
      () => mockInvRepo.getPosition(
        accountId: 'acc-sek',
        categoryId: 'cat-idx',
        assetId: 'asset-bbca',
      ),
    ).thenAnswer((_) async => const Success(null));

    String? errorMsg;
    var submitted = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          accountsWithBalancesProvider.overrideWith((_) => Stream.value([])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: InvestmentTradeFormSection(
                mode: InvestmentEntryMode.sell,
                accounts: [rdn, sekuritas],
                categories: [idxCat],
                assets: [bbca],
                onSubmitted: () => submitted = true,
                onError: (msg) => errorMsg = msg,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Available to sell: 125.5 BBCA'), findsOneWidget);
    expect(find.text('Max'), findsOneWidget);
    expect(find.textContaining('Buying Power:'), findsNothing);
    expect(find.text('+ New Asset (enter code & name)'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Units / Shares'),
      '150',
    );
    await tester.enterText(find.byType(HeroMoneyInputField), '9500');
    await tester.ensureVisible(find.text('Record Sell Order'));
    await tester.tap(find.text('Record Sell Order'));
    await tester.pumpAndSettle();

    expect(submitted, isFalse);
    expect(
      errorMsg,
      'Insufficient units to sell. Available in Stockbit RDN: 125.5 BBCA.',
    );

    await tester.ensureVisible(find.text('Max'));
    await tester.tap(find.text('Max'));
    await tester.pumpAndSettle();
    final unitsField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Units / Shares'),
    );
    expect(unitsField.controller?.text, '125.5');

    // Switching to second account updates available sellable units cleanly.
    await tester.ensureVisible(find.text('Stockbit RDN (IDR)'));
    await tester.tap(find.text('Stockbit RDN (IDR)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BCA Sekuritas (IDR)').last);
    await tester.pumpAndSettle();

    expect(find.text('Available to sell: 0 BBCA'), findsOneWidget);
    expect(find.text('Max'), findsNothing);
  });

  testWidgets(
      'InvestmentTradeFormSection supports Gold total-paid entry and Deposito principal mode with live code suggestion',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 18);

    final account = Account(
      id: 'acc-inv',
      name: 'Multi Asset',
      accountType: AccountType.investment,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final category = Category(
      id: 'cat-alt',
      name: 'Gold & Cash',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final createdGold = Asset(
      id: 'asset-gold',
      ticker: 'GOLD-ANTAM',
      name: 'Antam',
      assetClass: AssetClass.commodity,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      lastPrice: Decimal.fromInt(1600000),
      isManualOverride: true,
      unitLabel: 'g',
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-inv'))
        .thenAnswer((_) async => const Success(100000000));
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
        unitLabel: any(named: 'unitLabel'),
        interestRateBps: any(named: 'interestRateBps'),
        maturityDate: any(named: 'maturityDate'),
      ),
    ).thenAnswer((_) async => Success(createdGold));
    when(() => mockLedgerRepo.recordAssetBuy(any())).thenAnswer(
      (_) async => Success(
        LedgerTransaction(
          id: 'tx-gold',
          txType: TransactionType.assetBuy,
          occurredAt: now,
          description: 'Buy Gold',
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
              padding: const EdgeInsets.all(16),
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

    // Switch Asset Type to Gold / Commodity.
    await tester.tap(find.byType(DropdownButtonFormField<AssetClass>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Gold / Commodity').last);
    await tester.pumpAndSettle();

    // Typing name live-suggests GOLD-ANTAM in the editable code field.
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name'),
      'Antam',
    );
    await tester.pump();
    final codeField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
    );
    expect(codeField.controller?.text, 'GOLD-ANTAM');

    // Switch to Total Paid mode for 2.5 grams @ 4,000,000 -> 1,600,000 / g.
    await tester.tap(find.text('Total Paid'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Weight (grams)'),
      '2.5',
    );
    await tester.enterText(find.byType(HeroMoneyInputField), '4000000');
    await tester.pump();

    expect(find.textContaining('Implied Price / g: IDR 1,600,000'), findsOneWidget);

    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.tap(find.text('Record Buy Order'));
    await tester.pumpAndSettle();

    expect(submitted, isTrue);
    final capturedBuy =
        verify(() => mockLedgerRepo.recordAssetBuy(captureAny()))
            .captured
            .single as RecordAssetBuyCommand;
    expect(capturedBuy.units, Decimal.parse('2.5'));
    expect(capturedBuy.unitPrice, Decimal.fromInt(1600000));
    verify(
      () => mockInvRepo.createAsset(
        ticker: 'GOLD-ANTAM',
        name: 'Antam',
        assetClass: AssetClass.commodity,
        currency: 'IDR',
        priceSource: PriceSource.manual,
        initialPrice: Decimal.fromInt(1600000),
        isManualOverride: true,
        unitLabel: 'g',
      ),
    ).called(1);

    // Switch Asset Type to Deposito: hides units & submits principal as unitPrice=1.
    submitted = false;
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('deposito-scope'),
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              key: const ValueKey('deposito-scroll'),
              padding: const EdgeInsets.all(16),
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

    await tester.ensureVisible(find.byType(DropdownButtonFormField<AssetClass>));
    await tester.tap(find.byType(DropdownButtonFormField<AssetClass>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Deposito').last);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'Units / Shares'), findsNothing);
    expect(find.text('Principal Amount'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name'),
      'BCA 3 Bulan',
    );
    await tester.pump();
    final depCodeField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
    );
    expect(depCodeField.controller?.text, 'DEP-BCA-3');

    await tester.enterText(
      find.widgetWithText(TextField, 'Rate (% p.a.)'),
      '4.5',
    );
    await tester.enterText(find.byType(HeroMoneyInputField), '50000000');
    await tester.ensureVisible(find.text('Record Deposito'));
    await tester.tap(find.text('Record Deposito'));
    await tester.pumpAndSettle();

    expect(submitted, isTrue);
    final capturedDepBuy =
        verify(() => mockLedgerRepo.recordAssetBuy(captureAny()))
            .captured
            .single as RecordAssetBuyCommand;
    expect(capturedDepBuy.units, Decimal.fromInt(50000000));
    expect(capturedDepBuy.unitPrice, Decimal.one);
    verify(
      () => mockInvRepo.createAsset(
        ticker: 'DEP-BCA-3',
        name: 'BCA 3 Bulan',
        assetClass: AssetClass.deposito,
        currency: 'IDR',
        priceSource: PriceSource.manual,
        initialPrice: Decimal.one,
        isManualOverride: true,
        interestRateBps: 450,
      ),
    ).called(1);
  });

  testWidgets(
      'ScopedHoldingsSectionList renders Gold weight units and Deposito cumulative interest yield',
      (tester) async {
    final now = DateTime.utc(2026, 12, 18);
    final goldHolding = AssetHoldingSummary(
      position: AssetPosition(
        id: 'pos-gold',
        accountId: 'acc-1',
        categoryId: 'cat-1',
        assetId: 'asset-gold',
        unitsHeld: Decimal.parse('2.5'),
        totalCostBasisMinor: 4000000,
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        currency: 'IDR',
        updatedAt: now,
      ),
      asset: Asset(
        id: 'asset-gold',
        ticker: 'GOLD-ANTAM',
        name: 'Antam Gold',
        assetClass: AssetClass.commodity,
        currency: 'IDR',
        priceSource: PriceSource.manual,
        lastPrice: Decimal.fromInt(1700000),
        isManualOverride: true,
        unitLabel: 'g',
        createdAt: now,
        updatedAt: now,
      ),
      accountName: 'Pegadaian & Bank',
      categoryName: 'Gold & Cash',
      uninvestedCashMinor: 0,
      averageCostPerUnit: Decimal.fromInt(1600000),
      currentMarketValueMinor: 4250000,
      unrealizedPlMinor: 250000,
      unrealizedPlPercent: Decimal.parse('6.25'),
      baseCurrency: 'IDR',
      currentMarketValueBaseMinor: 4250000,
      totalCostBasisBaseMinor: 4000000,
      unrealizedPlBaseMinor: 250000,
      realizedPlBaseMinor: 0,
      totalDividendsBaseMinor: 0,
    );
    final depositoHolding = AssetHoldingSummary(
      position: AssetPosition(
        id: 'pos-dep',
        accountId: 'acc-1',
        categoryId: 'cat-1',
        assetId: 'asset-dep',
        unitsHeld: Decimal.fromInt(50000000),
        totalCostBasisMinor: 50000000,
        realizedPlMinor: 0,
        totalDividendsMinor: 160000,
        currency: 'IDR',
        updatedAt: now,
      ),
      asset: Asset(
        id: 'asset-dep',
        ticker: 'DEP-BCA',
        name: 'BCA Deposito 3M',
        assetClass: AssetClass.deposito,
        currency: 'IDR',
        priceSource: PriceSource.manual,
        lastPrice: Decimal.one,
        isManualOverride: true,
        interestRateBps: 450,
        createdAt: now,
        updatedAt: now,
      ),
      accountName: 'Pegadaian & Bank',
      categoryName: 'Gold & Cash',
      uninvestedCashMinor: 0,
      averageCostPerUnit: Decimal.one,
      currentMarketValueMinor: 50000000,
      unrealizedPlMinor: 0,
      unrealizedPlPercent: Decimal.zero,
      baseCurrency: 'IDR',
      currentMarketValueBaseMinor: 50000000,
      totalCostBasisBaseMinor: 50000000,
      unrealizedPlBaseMinor: 0,
      realizedPlBaseMinor: 0,
      totalDividendsBaseMinor: 160000,
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ScopedHoldingsSectionList(
                holdings: [goldHolding, depositoHolding],
                baseCurrency: 'IDR',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GOLD-ANTAM'), findsOneWidget);
    expect(find.text('2.5 g'), findsOneWidget);
    expect(find.text('DEP-BCA'), findsOneWidget);
    expect(find.text('4.5% p.a.'), findsOneWidget);
    expect(find.text('Principal'), findsOneWidget);
    expect(find.text('Fixed Par'), findsOneWidget);
    expect(find.text('+160,000'), findsOneWidget);
    expect(find.text('+0.32% yield'), findsOneWidget);
  });

  testWidgets(
      'Edit Asset dialog allows reclassifying a Stock to Deposito with interest rate metadata',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 18);

    final account = Account(
      id: 'acc-rdn',
      name: 'Bank BCA',
      accountType: AccountType.investment,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final category = Category(
      id: 'cat-inv',
      name: 'Low Risk',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final legacyStock = Asset(
      id: 'asset-dep-legacy',
      ticker: 'DEP-BCA',
      name: 'BCA Deposito 3M',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.one,
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-rdn'))
        .thenAnswer((_) async => const Success(50000000));
    when(
      () => mockInvRepo.updateAsset(
        assetId: any(named: 'assetId'),
        ticker: any(named: 'ticker'),
        name: any(named: 'name'),
        assetClass: any(named: 'assetClass'),
        currency: any(named: 'currency'),
        unitLabel: any(named: 'unitLabel'),
        interestRateBps: any(named: 'interestRateBps'),
        maturityDate: any(named: 'maturityDate'),
        clearUnitLabel: any(named: 'clearUnitLabel'),
        clearInterestRateBps: any(named: 'clearInterestRateBps'),
        clearMaturityDate: any(named: 'clearMaturityDate'),
      ),
    ).thenAnswer(
      (_) async => Success(
        Asset(
          id: legacyStock.id,
          ticker: legacyStock.ticker,
          name: legacyStock.name,
          assetClass: AssetClass.deposito,
          currency: 'IDR',
          priceSource: PriceSource.manual,
          lastPrice: Decimal.one,
          isManualOverride: true,
          interestRateBps: 450,
          createdAt: now,
          updatedAt: now,
        ),
      ),
    );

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
              padding: const EdgeInsets.all(16),
              child: InvestmentTradeFormSection(
                mode: InvestmentEntryMode.buy,
                accounts: [account],
                categories: [category],
                assets: [legacyStock],
                onSubmitted: () {},
                onError: (msg) => fail('Unexpected error: $msg'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit asset name & code'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(DropdownButtonFormField<String>),
      ).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deposito').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Interest Rate (% p.a., optional)'),
      '4.5',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(
      () => mockInvRepo.updateAsset(
        assetId: 'asset-dep-legacy',
        ticker: 'DEP-BCA',
        name: 'BCA Deposito 3M',
        assetClass: AssetClass.deposito,
        interestRateBps: 450,
        clearUnitLabel: true,
        clearMaturityDate: true,
      ),
    ).called(1);
    expect(find.text('Edit Asset'), findsNothing);
  });

  testWidgets(
      'InvestmentTradeFormSection lets user set Market US / Global on new ETF bought from IDR account and convert cash impact',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 18);

    final idrBroker = Account(
      id: 'acc-idr',
      name: 'Global IDR',
      accountType: AccountType.investment,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final category = Category(
      id: 'cat-us',
      name: 'US ETFs',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final createdSpy = Asset(
      id: 'asset-spy',
      ticker: 'SPY',
      name: 'SPDR S&P 500 ETF',
      assetClass: AssetClass.etf,
      currency: 'USD',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.fromInt(700),
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-idr'))
        .thenAnswer((_) async => const Success(50000000));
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
        unitLabel: any(named: 'unitLabel'),
        interestRateBps: any(named: 'interestRateBps'),
        maturityDate: any(named: 'maturityDate'),
      ),
    ).thenAnswer((_) async => Success(createdSpy));
    when(() => mockLedgerRepo.recordAssetBuy(any())).thenAnswer(
      (_) async => Success(
        LedgerTransaction(
          id: 'tx-spy',
          txType: TransactionType.assetBuy,
          occurredAt: now,
          description: 'Buy SPY',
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
          allFxRatesProvider.overrideWith(
            (_) => Stream.value([
              FxRate(
                baseCurrency: 'USD',
                quoteCurrency: 'IDR',
                rate: Decimal.fromInt(16000),
                source: FxRateSource.frankfurter,
                fetchedAt: now,
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: InvestmentTradeFormSection(
                mode: InvestmentEntryMode.buy,
                accounts: [idrBroker],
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

    // Pick ETF + Market US / Global while Brokerage Account is IDR.
    expect(find.text('Quote Currency'), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<AssetClass>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('ETF · Auto-synced').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<AssetMarket>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('US / Global').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
      'SPY',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name'),
      'SPDR S&P 500 ETF',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Units / Shares'),
      '2',
    );
    await tester.enterText(find.byType(HeroMoneyInputField), '700');
    await tester.pump();

    expect(
      find.textContaining('Converted (USD → IDR @ 16,000): IDR 22,400,000'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Total Cash Impact: -IDR 22,400,000'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.tap(find.text('Record Buy Order'));
    await tester.pumpAndSettle();

    expect(submitted, isTrue);
    verify(
      () => mockInvRepo.createAsset(
        ticker: 'SPY',
        name: 'SPDR S&P 500 ETF',
        assetClass: AssetClass.etf,
        currency: 'USD',
        priceSource: PriceSource.yahoo,
        initialPrice: Decimal.fromInt(700),
      ),
    ).called(1);
  });

  testWidgets(
      'AssetPickerField searches assets cleanly and submitting a new asset does not flash duplicate ticker warning',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 18);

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
      name: 'Portfolio',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final bbca = Asset(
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
    final gold = Asset(
      id: 'asset-gold',
      ticker: 'GOLD-ANTAM',
      name: 'Antam Gold',
      assetClass: AssetClass.commodity,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      lastPrice: Decimal.fromInt(1600000),
      unitLabel: 'g',
      createdAt: now,
      updatedAt: now,
    );
    final tlkm = Asset(
      id: 'asset-tlkm',
      ticker: 'TLKM',
      name: 'Telkom Indonesia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.fromInt(3000),
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-rdn'))
        .thenAnswer((_) async => const Success(50000000));

    // Simulate stream emitting the created asset immediately during buy submit.
    final assetsNotifier = ValueNotifier<List<Asset>>([bbca, gold]);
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
        unitLabel: any(named: 'unitLabel'),
        interestRateBps: any(named: 'interestRateBps'),
        maturityDate: any(named: 'maturityDate'),
      ),
    ).thenAnswer((_) async {
      assetsNotifier.value = [bbca, gold, tlkm];
      return Success(tlkm);
    });
    when(() => mockLedgerRepo.recordAssetBuy(any())).thenAnswer(
      (_) async => const Err(ValidationFailure('Simulated cash check failure')),
    );

    String? errorMsg;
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
              padding: const EdgeInsets.all(16),
              child: ValueListenableBuilder<List<Asset>>(
                valueListenable: assetsNotifier,
                builder: (_, currentAssets, __) => InvestmentTradeFormSection(
                  mode: InvestmentEntryMode.buy,
                  accounts: [account],
                  categories: [category],
                  assets: currentAssets,
                  onSubmitted: () {},
                  onError: (msg) => errorMsg = msg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1) Open searchable AssetPickerField and filter for Antam Gold.
    await tester.tap(find.byType(AssetPickerField));
    await tester.pumpAndSettle();
    expect(find.text('Select Asset'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search (e.g. BBCA, Antam, Deposito)'),
      'antam',
    );
    await tester.pumpAndSettle();
    expect(find.text('Antam Gold'), findsOneWidget);
    expect(find.text('Bank Central Asia'), findsNothing);

    await tester.tap(find.text('Antam Gold'));
    await tester.pumpAndSettle();
    expect(find.text('GOLD-ANTAM — Antam Gold'), findsOneWidget);

    // 2) Switch to + New Asset, create TLKM -> no duplicate warning flash on rebuild.
    await tester.tap(find.byType(AssetPickerField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ New Asset (enter code & name)').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
      'TLKM',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name'),
      'Telkom Indonesia',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Units / Shares'),
      '100',
    );
    await tester.enterText(find.byType(HeroMoneyInputField), '3000');

    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.tap(find.text('Record Buy Order'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Already inputted'), findsNothing);
    expect(errorMsg, 'Simulated cash check failure');
    expect(find.text('TLKM — Telkom Indonesia'), findsOneWidget);
  });

  testWidgets(
      'Edit Asset preserves existing investment currency when changing asset type without changing Market',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 18);

    final account = Account(
      id: 'acc-sgd',
      name: 'FSMOne SGD',
      accountType: AccountType.investment,
      currency: 'SGD',
      createdAt: now,
      updatedAt: now,
    );
    final category = Category(
      id: 'cat-intl',
      name: 'Global Portfolio',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final sgxEtf = Asset(
      id: 'asset-es3',
      ticker: 'ES3.SI',
      name: 'SPDR STI ETF',
      assetClass: AssetClass.stock,
      currency: 'SGD',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.parse('3.65'),
      createdAt: now,
      updatedAt: now,
    );

    when(() => mockLedgerRepo.getAccountCashBalanceMinor('acc-sgd'))
        .thenAnswer((_) async => const Success(500000));
    when(
      () => mockInvRepo.updateAsset(
        assetId: any(named: 'assetId'),
        ticker: any(named: 'ticker'),
        name: any(named: 'name'),
        assetClass: any(named: 'assetClass'),
        currency: any(named: 'currency'),
        externalId: any(named: 'externalId'),
        clearExternalId: any(named: 'clearExternalId'),
        unitLabel: any(named: 'unitLabel'),
        interestRateBps: any(named: 'interestRateBps'),
        maturityDate: any(named: 'maturityDate'),
        clearUnitLabel: any(named: 'clearUnitLabel'),
        clearInterestRateBps: any(named: 'clearInterestRateBps'),
        clearMaturityDate: any(named: 'clearMaturityDate'),
      ),
    ).thenAnswer((_) async => Success(sgxEtf));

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
              padding: const EdgeInsets.all(16),
              child: InvestmentTradeFormSection(
                mode: InvestmentEntryMode.buy,
                accounts: [account],
                categories: [category],
                assets: [sgxEtf],
                onSubmitted: () {},
                onError: (msg) => fail('Unexpected error: $msg'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit asset name & code'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(DropdownButtonFormField<String>),
      ).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ETF').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(
      () => mockInvRepo.updateAsset(
        assetId: 'asset-es3',
        ticker: 'ES3.SI',
        name: 'SPDR STI ETF',
        assetClass: AssetClass.etf,
        currency: null,
        clearExternalId: false,
        clearUnitLabel: true,
        clearInterestRateBps: true,
        clearMaturityDate: true,
      ),
    ).called(1);
  });

  testWidgets(
      'Root CategoryExplorerScreen in Investments workspace displays Realized + Yield combining realized P/L and dividends',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockMarketCache = _MockMarketCacheRepository();
    when(
      () => mockMarketCache.getSetting(
        any(),
        defaultValue: any(named: 'defaultValue'),
      ),
    ).thenAnswer((_) async => const Success(''));

    final now = DateTime.utc(2026, 12, 19);
    final portfolioCat = Category(
      id: 'cat-port',
      name: 'IDX Stocks',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final rollup = CategoryRollup(
      category: portfolioCat,
      baseCurrency: 'IDR',
      uninvestedCashMinor: 500000,
      uninvestedCashByCurrency: const {'IDR': 500000},
      totalInvestedMinor: 2000000,
      currentPortfolioValueMinor: 2200000,
      unrealizedPlMinor: 200000,
      unrealizedPlPercent: Decimal.fromInt(10),
      realizedPlMinor: 125000,
      totalDividendsMinor: 50000,
      spentThisMonthMinor: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          marketCacheRepositoryProvider.overrideWithValue(mockMarketCache),
          activeWorkspaceProvider.overrideWith((_) => AppWorkspace.investments),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          rootCategoryRollupsProvider.overrideWith((_) => Stream.value([rollup])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CategoryExplorerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Realized + Yield'), findsOneWidget);
    expect(find.text('Realized P/L'), findsNothing);
    expect(find.text('+IDR 175,000'), findsOneWidget);
  });

  testWidgets(
      'P/L percentages display up to two decimal places across Overview and Category views',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockMarketCache = _MockMarketCacheRepository();
    when(
      () => mockMarketCache.getSetting(
        any(),
        defaultValue: any(named: 'defaultValue'),
      ),
    ).thenAnswer((_) async => const Success(''));

    final now = DateTime.utc(2026, 12, 19);
    final portfolioCat = Category(
      id: 'cat-2dp',
      name: 'US ETFs',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final rollup = CategoryRollup(
      category: portfolioCat,
      baseCurrency: 'IDR',
      uninvestedCashMinor: 0,
      uninvestedCashByCurrency: const {},
      totalInvestedMinor: 10000000,
      currentPortfolioValueMinor: 11234000,
      unrealizedPlMinor: 1234000,
      unrealizedPlPercent: Decimal.parse('12.34'),
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
      spentThisMonthMinor: 0,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
          marketCacheRepositoryProvider.overrideWithValue(mockMarketCache),
          activeWorkspaceProvider.overrideWith((_) => AppWorkspace.investments),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          rootCategoryRollupsProvider.overrideWith((_) => Stream.value([rollup])),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  InvestmentPortfolioHeroCard(
                    baseCurrency: 'IDR',
                    buyingPowerMinor: 0,
                    marketValueMinor: 11234000,
                    investedCostBasisMinor: 10000000,
                    totalPlMinor: 1234000,
                    plPercent: Decimal.parse('12.34'),
                  ),
                  RootCategoryBreakdownList(
                    rollups: [
                      CategoryRollup(
                        category: portfolioCat,
                        baseCurrency: 'IDR',
                        uninvestedCashMinor: 0,
                        uninvestedCashByCurrency: const {},
                        totalInvestedMinor: 10000000,
                        currentPortfolioValueMinor: 9655000,
                        unrealizedPlMinor: -345000,
                        unrealizedPlPercent: Decimal.parse('-3.45'),
                        realizedPlMinor: 0,
                        totalDividendsMinor: 0,
                        spentThisMonthMinor: 0,
                      ),
                    ],
                    onSelectCategory: (_) {},
                  ),
                  CategoryRollupHeaderCard(rollup: rollup),
                  const SizedBox(
                    height: 360,
                    child: CategoryExplorerScreen(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+12.34% P/L'), findsOneWidget);
    expect(find.text('-3.45% P/L'), findsOneWidget);
    expect(find.textContaining('(+12.34%)'), findsOneWidget);
    // Header card badge + CategoryExplorer root header + CategoryExplorer row badge
    expect(find.text('+12.34%'), findsNWidgets(3));
  });

  testWidgets(
      'Record forms expose Title and Memo (Optional) across Expense, Deposit, Transfer, and Trade and round-trip note on create/edit',
      (tester) async {
    final mockLedgerRepo = _MockLedgerRepository();
    final mockDailyAnalytics = _MockDailyAnalyticsRepository();
    final mockInvAnalytics = _MockInvestmentAnalyticsRepository();
    final now = DateTime.utc(2026, 12, 19);

    final dailyAccount = Account(
      id: 'acc-cash',
      name: 'BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final invAccount = Account(
      id: 'acc-inv',
      name: 'Nanovest',
      accountType: AccountType.investment,
      currency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final expenseCat = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final invCat = Category(
      id: 'cat-etf',
      name: 'US ETFs',
      categoryType: CategoryType.investment,
      createdAt: now,
      updatedAt: now,
    );
    final asset = Asset(
      id: 'asset-bbca',
      ticker: 'BBCA',
      name: 'Bank BCA',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.fromInt(9000),
      createdAt: now,
      updatedAt: now,
    );

    RecordWithdrawalCommand? withdrawalCmd;
    RecordDepositCommand? depositCmd;
    RecordAccountTransferCommand? transferCmd;
    RecordAssetBuyCommand? buyCmd;
    UpdateTransactionCommand? updateCmd;

    when(() => mockLedgerRepo.recordWithdrawal(any())).thenAnswer((inv) async {
      withdrawalCmd = inv.positionalArguments.first as RecordWithdrawalCommand;
      return Success(
        LedgerTransaction(
          id: 'tx-w1',
          txType: TransactionType.withdrawal,
          occurredAt: now,
          description: withdrawalCmd!.description,
          note: withdrawalCmd!.note,
          baseCurrency: 'IDR',
          txCurrency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
          entries: const [],
        ),
      );
    });
    when(() => mockLedgerRepo.recordDeposit(any())).thenAnswer((inv) async {
      depositCmd = inv.positionalArguments.first as RecordDepositCommand;
      return Success(
        LedgerTransaction(
          id: 'tx-d1',
          txType: TransactionType.deposit,
          occurredAt: now,
          description: depositCmd!.description,
          note: depositCmd!.note,
          baseCurrency: 'IDR',
          txCurrency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
          entries: const [],
        ),
      );
    });
    when(() => mockLedgerRepo.recordAccountTransfer(any())).thenAnswer(
      (inv) async {
        transferCmd =
            inv.positionalArguments.first as RecordAccountTransferCommand;
        return Success(
          LedgerTransaction(
            id: 'tx-t1',
            txType: TransactionType.accountTransfer,
            occurredAt: now,
            description: transferCmd!.description,
            note: transferCmd!.note,
            baseCurrency: 'IDR',
            txCurrency: 'IDR',
            fxRateToBase: Decimal.one,
            createdAt: now,
            entries: const [],
          ),
        );
      },
    );
    when(() => mockLedgerRepo.recordAssetBuy(any())).thenAnswer((inv) async {
      buyCmd = inv.positionalArguments.first as RecordAssetBuyCommand;
      return Success(
        LedgerTransaction(
          id: 'tx-b1',
          txType: TransactionType.assetBuy,
          occurredAt: now,
          description: buyCmd!.description,
          note: buyCmd!.note,
          baseCurrency: 'IDR',
          txCurrency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
          entries: const [],
        ),
      );
    });
    when(() => mockLedgerRepo.updateTransaction(any())).thenAnswer((inv) async {
      updateCmd = inv.positionalArguments.first as UpdateTransactionCommand;
      return Success(
        LedgerTransaction(
          id: updateCmd!.transactionId,
          txType: TransactionType.withdrawal,
          occurredAt: updateCmd!.occurredAt,
          description: updateCmd!.description,
          note: updateCmd!.note,
          baseCurrency: 'IDR',
          txCurrency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
          entries: const [],
        ),
      );
    });
    when(
      () => mockDailyAnalytics.watchDailyAnalytics(
        monthsBack: any(named: 'monthsBack'),
        daysBack: any(named: 'daysBack'),
        baseCurrency: any(named: 'baseCurrency'),
      ),
    ).thenAnswer((_) => const Stream.empty());
    when(
      () => mockInvAnalytics.watchInvestmentAnalytics(
        monthsBack: any(named: 'monthsBack'),
        daysBack: any(named: 'daysBack'),
        baseCurrency: any(named: 'baseCurrency'),
      ),
    ).thenAnswer((_) => const Stream.empty());

    final sharedOverrides = [
      ledgerRepositoryProvider.overrideWithValue(mockLedgerRepo),
      baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
      accountsWithBalancesProvider.overrideWith(
        (_) => Stream.value([
          AccountWithBalance(
            account: dailyAccount,
            cashBalanceMinor: 100000,
          ),
        ]),
      ),
      allCategoriesProvider.overrideWith((_) => Stream.value([expenseCat])),
    ];

    Widget wrap(Widget home) => ProviderScope(
          overrides: sharedOverrides,
          child: MaterialApp(theme: AppTheme.light(), home: home),
        );

    // 1) Expense create with Title + Memo.
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: SingleChildScrollView(
            child: SimpleCashFormSection(
              isAdjustment: false,
              accounts: [dailyAccount],
              categories: [expenseCat],
              quickCategories: const [],
              onSubmitted: () {},
              onError: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      '35000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Title (e.g. Kopi Kenangan)'),
      'Lunch',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Memo (Optional)'),
      'Receipt #101 with team',
    );
    await tester.tap(find.text('Record Outflow'));
    await tester.pumpAndSettle();

    expect(withdrawalCmd?.description, 'Lunch');
    expect(withdrawalCmd?.note, 'Receipt #101 with team');

    // 2) Deposit create with Title + Memo.
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: SingleChildScrollView(
            child: DepositFormSection(
              accounts: [dailyAccount],
              submitLabel: 'Record Deposit',
              onSubmitted: () {},
              onError: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Amount'),
      '5000000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Title (e.g. Salary / Bonus)'),
      'December Salary',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Memo (Optional)'),
      'Payroll batch B',
    );
    await tester.tap(find.text('Record Deposit'));
    await tester.pumpAndSettle();

    expect(depositCmd?.description, 'December Salary');
    expect(depositCmd?.note, 'Payroll batch B');

    // 3) Transfer create with Title + Memo.
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: SingleChildScrollView(
            child: TransferReallocationFormSection(
              accounts: [dailyAccount, invAccount],
              onSubmitted: () {},
              onError: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Transfer Amount'),
      '1000000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Title (e.g. Fund Brokerage)'),
      'Top up Nanovest',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Memo (Optional)'),
      'BI-FAST transfer',
    );
    await tester.ensureVisible(find.text('Record Neutral Transfer'));
    await tester.tap(find.text('Record Neutral Transfer'));
    await tester.pumpAndSettle();

    expect(transferCmd?.description, 'Top up Nanovest');
    expect(transferCmd?.note, 'BI-FAST transfer');

    // 4) Investment Trade buy with Title + Memo.
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: SingleChildScrollView(
            child: InvestmentTradeFormSection(
              mode: InvestmentEntryMode.buy,
              accounts: [invAccount],
              categories: [invCat],
              assets: [asset],
              onSubmitted: () {},
              onError: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Units / Shares'),
      '1',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Unit Price'),
      '9000',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Title / Description'),
      'Buy BBCA',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Memo (Optional)'),
      'Monthly DCA tranche',
    );
    await tester.ensureVisible(find.text('Record Buy Order'));
    await tester.tap(find.text('Record Buy Order'));
    await tester.pumpAndSettle();

    expect(buyCmd?.description, 'Buy BBCA');
    expect(buyCmd?.note, 'Monthly DCA tranche');

    // 5) Edit prefills Memo and clears it to null when emptied; TransactionDetailScreen shows non-empty Memo.
    final editableTx = LedgerTransaction(
      id: 'tx-edit-memo',
      txType: TransactionType.withdrawal,
      occurredAt: now,
      description: 'Dinner',
      note: 'Old memo',
      baseCurrency: 'IDR',
      txCurrency: 'IDR',
      fxRateToBase: Decimal.one,
      createdAt: now,
      entries: [
        LedgerEntry(
          id: 'e-1',
          transactionId: 'tx-edit-memo',
          accountId: dailyAccount.id,
          categoryId: expenseCat.id,
          entryRole: LedgerEntryRole.outflow,
          amountMinor: -50000,
          currency: 'IDR',
          fxRateToBase: Decimal.one,
          createdAt: now,
        ),
      ],
    );

    await tester.pumpWidget(
      wrap(TransactionDetailScreen(transaction: editableTx)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Old memo'), findsOneWidget);

    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: SingleChildScrollView(
            child: SimpleCashFormSection(
              isAdjustment: false,
              accounts: [dailyAccount],
              categories: [expenseCat],
              quickCategories: const [],
              initialTransaction: editableTx,
              onSubmitted: () {},
              onError: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.widgetWithText(TextField, 'Old memo'),
      findsOneWidget,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Memo (Optional)'),
      '   ',
    );
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(updateCmd?.note, isNull);
  });

  testWidgets(
      'Overview Daily Accounts and Brokerage Accounts cards render subtype icons matching Accounts page',
      (tester) async {
    final now = DateTime.utc(2026, 12, 23);
    final wallet = AccountWithBalance(
      account: Account(
        id: 'acc-ovo',
        name: 'OVO',
        accountType: AccountType.daily,
        subtype: AccountSubtype.eWallet,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 150000,
      investedAssetsMinor: 0,
    );
    final broker = AccountWithBalance(
      account: Account(
        id: 'acc-rdn',
        name: 'Stockbit RDN',
        accountType: AccountType.investment,
        subtype: AccountSubtype.brokerage,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      ),
      cashBalanceMinor: 250000,
      investedAssetsMinor: 1000000,
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DailyOverviewBody(
                    baseCurrency: 'IDR',
                    fxTable: null,
                    selectedMonth: DateTime.utc(2026, 12, 1),
                    periodSummary: DailyCashFlowSummary(
                      baseCurrency: 'IDR',
                      monthStart: DateTime.utc(2026, 12, 1),
                      carriedOverMinor: 0,
                      monthlyInflowMinor: 150000,
                      monthlyOutflowMinor: 0,
                      availableDailyCashMinor: 150000,
                    ),
                    dailyAccounts: [wallet],
                    expenseRollups: const [],
                    transactions: const [],
                    accountNames: const {},
                    categoryNames: const {},
                    isPrivate: false,
                    onTogglePrivacy: () {},
                    onManageAccounts: () {},
                    onExploreCategories: () {},
                    onSelectCategory: (_) {},
                    onOpenHistory: () {},
                    onEditTransaction: (_) {},
                    onDeleteTransaction: (_) {},
                  ),
                  InvestmentOverviewBody(
                    baseCurrency: 'IDR',
                    fxTable: null,
                    buyingPowerBaseMinor: 250000,
                    brokerageAccounts: [broker],
                    investmentRollups: const <CategoryRollup>[],
                    transactions: const [],
                    accountNames: const {},
                    categoryNames: const {},
                    isPrivate: false,
                    onTogglePrivacy: () {},
                    onManageAccounts: () {},
                    onExploreCategories: () {},
                    onSelectCategory: (_) {},
                    onOpenHistory: () {},
                    onEditTransaction: (_) {},
                    onDeleteTransaction: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.account_balance_wallet_outlined), findsOneWidget);
    expect(find.byIcon(Icons.candlestick_chart_outlined), findsOneWidget);
  });
}
