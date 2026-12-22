import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/asset_pl_list_card.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/holding_summary_tile.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_position.dart';
import 'package:moneymanager_mobile/features/investments/domain/repositories/investment_repository.dart';
import 'package:moneymanager_mobile/features/investments/presentation/screens/asset_registry_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/asset_picker_field.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_api_key_store.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class _MockInvestmentRepository extends Mock implements InvestmentRepository {}

class _MockMarketCacheRepository extends Mock implements MarketCacheRepository {}

class _FakeMarketApiKeyStore implements MarketApiKeyStore {
  @override
  Future<Map<String, String>> readAllKeys(Iterable<String> keys) async =>
      {for (final k in keys) k: ''};

  @override
  Future<String> readKey(String key) async => '';

  @override
  Future<void> writeAllKeys(Map<String, String> entries) async {}

  @override
  Future<void> writeKey(String key, String value) async {}
}

void main() {
  setUpAll(() {
    registerFallbackValue(AssetClass.stock);
    registerFallbackValue(PriceSource.yahoo);
    registerFallbackValue(Decimal.zero);
  });

  testWidgets(
      'AssetRegistryScreen registers new asset, edits metadata, confirms delete on unused, and blocks delete on in-use asset',
      (tester) async {
    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 19);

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
    final unusedGold = Asset(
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
    final createdSpy = Asset(
      id: 'asset-spy',
      ticker: 'SPY',
      name: 'SPDR S&P 500 ETF',
      assetClass: AssetClass.etf,
      currency: 'USD',
      priceSource: PriceSource.yahoo,
      lastPrice: Decimal.fromInt(590),
      createdAt: now,
      updatedAt: now,
    );

    final assetsNotifier = ValueNotifier<List<Asset>>([bbca, unusedGold]);
    final impacts = {
      bbca.id: const AssetDeletionImpact(
        assetId: 'asset-bbca',
        positionCount: 1,
        tradeRecordCount: 2,
      ),
    };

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
      assetsNotifier.value = [bbca, unusedGold, createdSpy];
      return Success(createdSpy);
    });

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
    ).thenAnswer((_) async => Success(unusedGold));

    when(() => mockInvRepo.deleteAsset(unusedGold.id)).thenAnswer((_) async {
      assetsNotifier.value = [bbca, createdSpy];
      return const Success(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          investmentRepositoryProvider.overrideWithValue(mockInvRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allAssetsProvider.overrideWith(
            (ref) => Stream.multi((controller) {
              controller.add(assetsNotifier.value);
              void listener() => controller.add(assetsNotifier.value);
              assetsNotifier.addListener(listener);
              ref.onDispose(() => assetsNotifier.removeListener(listener));
            }),
          ),
          assetDeletionImpactsProvider.overrideWith((_) => Stream.value(impacts)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AssetRegistryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Asset Registry'), findsOneWidget);
    expect(find.text('BBCA'), findsOneWidget);
    expect(find.text('GOLD-ANTAM'), findsOneWidget);
    expect(find.text('In use'), findsOneWidget);

    // 1) Tapping Delete on in-use asset blocks deletion cleanly.
    await tester.tap(find.byTooltip('In use (2 trades, 1 holding record)'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Cannot delete BBCA: already used in 2 trades, 1 holding record.'),
      findsOneWidget,
    );
    verifyNever(() => mockInvRepo.deleteAsset(bbca.id));

    // 2) Tapping Add opens Register Asset dialog -> creates ETF with US / Global.
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('Register Asset'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(DropdownButtonFormField<String>),
      ).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('ETF').last);
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(DropdownButtonFormField<String>),
      ).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('US / Global').last);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
      'SPY',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name / Description'),
      'SPDR S&P 500 ETF',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Starting Price (USD, optional)'),
      '590',
    );
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();

    verify(
      () => mockInvRepo.createAsset(
        ticker: 'SPY',
        name: 'SPDR S&P 500 ETF',
        assetClass: AssetClass.etf,
        currency: 'USD',
        priceSource: PriceSource.yahoo,
        initialPrice: Decimal.fromInt(590),
        isManualOverride: false,
      ),
    ).called(1);
    expect(find.text('SPY'), findsOneWidget);

    // 3) Edit unused asset -> saves updated description.
    await tester.tap(find.byTooltip('Edit GOLD-ANTAM'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Asset'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Name / Description'),
      'Antam Gold Bar',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(
      () => mockInvRepo.updateAsset(
        assetId: unusedGold.id,
        ticker: 'GOLD-ANTAM',
        name: 'Antam Gold Bar',
        unitLabel: 'g',
        clearUnitLabel: false,
        clearInterestRateBps: false,
        clearMaturityDate: false,
      ),
    ).called(1);

    // 4) Delete unused asset -> asks confirmation and deletes.
    await tester.tap(find.byTooltip('Delete GOLD-ANTAM'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Asset?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    verify(() => mockInvRepo.deleteAsset(unusedGold.id)).called(1);
    expect(find.text('GOLD-ANTAM'), findsNothing);
  });

  testWidgets('Settings and AssetPickerField navigate to AssetRegistryScreen',
      (tester) async {
    final mockInvRepo = _MockInvestmentRepository();
    final mockMarketCache = _MockMarketCacheRepository();
    when(
      () => mockMarketCache.getSetting(
        any(),
        defaultValue: any(named: 'defaultValue'),
      ),
    ).thenAnswer((_) async => const Success(''));

    final overrides = [
      investmentRepositoryProvider.overrideWithValue(mockInvRepo),
      marketCacheRepositoryProvider.overrideWithValue(mockMarketCache),
      marketApiKeyStoreProvider.overrideWithValue(_FakeMarketApiKeyStore()),
      baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
      themeModeSettingProvider.overrideWith((_) => Stream.value('system')),
      hideBalancesDefaultProvider.overrideWith((_) => Stream.value(false)),
      lastBackupAtProvider.overrideWith((_) => Stream.value('')),
      allAssetsProvider.overrideWith((_) => Stream.value(const [])),
      assetDeletionImpactsProvider.overrideWith((_) => Stream.value(const {})),
    ];

    // 1) Open from SettingsScreen.
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Asset Registry'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Asset Registry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Asset Registry'));
    await tester.pumpAndSettle();
    expect(find.byType(AssetRegistryScreen), findsOneWidget);

    // 2) Open from AssetPickerField Manage action.
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: overrides,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: AssetPickerField(
                assets: const [],
                selectedValue: null,
                newAssetSentinel: '__new__',
                allowNewAsset: true,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(AssetPickerField));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage'));
    await tester.pumpAndSettle();
    expect(find.byType(AssetRegistryScreen), findsOneWidget);
  });

  testWidgets(
      'Long asset tickers do not overflow at 320px across AssetRegistryScreen, AssetPickerField, HoldingSummaryTile, and AssetPlSection, and form caps input at 10 chars',
      (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final mockInvRepo = _MockInvestmentRepository();
    final now = DateTime.utc(2026, 12, 19);
    const longTicker = 'LEGACY-VERY-LONG-ASSET-CODE-123';
    final longAsset = Asset(
      id: 'asset-long',
      ticker: longTicker,
      name: 'Very Long Legacy Instrument Description Name',
      assetClass: AssetClass.commodity,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      lastPrice: Decimal.fromInt(1600000),
      unitLabel: 'g',
      createdAt: now,
      updatedAt: now,
    );
    final longHolding = AssetHoldingSummary(
      position: AssetPosition(
        id: 'pos-long',
        accountId: 'acc-1',
        categoryId: 'cat-1',
        assetId: longAsset.id,
        unitsHeld: Decimal.fromInt(10),
        totalCostBasisMinor: 15000000,
        realizedPlMinor: 0,
        totalDividendsMinor: 0,
        currency: 'IDR',
        updatedAt: now,
      ),
      asset: longAsset,
      accountName: 'Main Brokerage',
      categoryName: 'Gold Bucket',
      uninvestedCashMinor: 0,
      averageCostPerUnit: Decimal.fromInt(1500000),
      currentMarketValueMinor: 16000000,
      unrealizedPlMinor: 1000000,
      unrealizedPlPercent: Decimal.parse('6.67'),
      baseCurrency: 'IDR',
      currentMarketValueBaseMinor: 16000000,
      totalCostBasisBaseMinor: 15000000,
      unrealizedPlBaseMinor: 1000000,
      realizedPlBaseMinor: 0,
      totalDividendsBaseMinor: 0,
    );
    final analyticsSummary = InvestmentAnalyticsSummary(
      baseCurrency: 'IDR',
      totalMarketValueMinor: 16000000,
      totalNetFundedMinor: 15000000,
      totalBuyingPowerMinor: 0,
      totalCostBasisMinor: 15000000,
      unrealizedPlMinor: 1000000,
      realizedPlMinor: 0,
      totalDividendsMinor: 0,
      performanceSeries: const [],
      portfolioAllocation: const [],
      assetPlItems: [
        AssetPlItem(
          assetId: longAsset.id,
          ticker: longTicker,
          name: longAsset.name,
          currency: 'IDR',
          marketValueMinor: 16000000,
          costBasisMinor: 15000000,
          unrealizedPlMinor: 1000000,
          realizedPlMinor: 0,
          dividendsMinor: 0,
          returnPercent: Decimal.parse('6.67'),
        ),
      ],
    );

    final overrides = [
      investmentRepositoryProvider.overrideWithValue(mockInvRepo),
      baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
      allAssetsProvider.overrideWith((_) => Stream.value([longAsset])),
      assetDeletionImpactsProvider.overrideWith(
        (_) => Stream.value({
          longAsset.id: const AssetDeletionImpact(
            assetId: 'asset-long',
            positionCount: 1,
            tradeRecordCount: 1,
          ),
        }),
      ),
    ];

    Widget wrap(Widget body) => ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(body: body),
          ),
        );

    await tester.pumpWidget(wrap(HoldingSummaryTile(holding: longHolding)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'HoldingSummaryTile overflow');

    await tester.pumpWidget(wrap(AssetPlSection(summary: analyticsSummary)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'AssetPlSection overflow');

    await tester.pumpWidget(
      wrap(
        SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(
                height: 360,
                child: AssetRegistryScreen(),
              ),
              AssetPickerField(
                assets: [longAsset],
                selectedValue: longAsset.id,
                newAssetSentinel: '__new__',
                allowNewAsset: true,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull, reason: 'AssetRegistryScreen / AssetPickerField overflow');

    // Open AssetPickerField sheet at 320px width -> also no overflow.
    await tester.tap(find.byType(AssetPickerField));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Open Add dialog and type > 10 chars -> capped at 10.
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
      'ABCDEFGHIJKL',
    );
    await tester.pump();
    final tickerField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Asset Code / Ticker'),
    );
    expect(tickerField.controller?.text, 'ABCDEFGHIJ');
  });
}
