import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';

class _SeqIdGenerator implements IdGenerator {
  int _seq = 0;

  @override
  String nextId() => 'id-${++_seq}';
}

void main() {
  late AppDatabase db;
  late InvestmentRepositoryImpl repo;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    repo = InvestmentRepositoryImpl(db.investmentDao, _SeqIdGenerator());
    await db.select(db.assets).get();
  });

  tearDown(() async {
    await db.close();
  });

  test('updateAsset edits name and code while enforcing unique ticker',
      () async {
    final bbca = (await repo.createAsset(
      ticker: 'BBCA',
      name: 'Bank BCA',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(9000),
    ))
        .valueOrNull!;

    await repo.createAsset(
      ticker: 'ADRO',
      name: 'Adaro Energy',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
    );

    // Same ticker, corrected description -> succeeds.
    final updatedDesc = await repo.updateAsset(
      assetId: bbca.id,
      ticker: 'bbca',
      name: 'Bank Central Asia',
    );
    expect(updatedDesc.isSuccess, isTrue);
    expect(updatedDesc.valueOrNull!.ticker, 'BBCA');
    expect(updatedDesc.valueOrNull!.name, 'Bank Central Asia');

    // Empty name -> rejected.
    final blank = await repo.updateAsset(
      assetId: bbca.id,
      ticker: 'BBCA',
      name: '   ',
    );
    expect(blank.isFailure, isTrue);

    // Conflicting code with ADRO -> rejected.
    final dup = await repo.updateAsset(
      assetId: bbca.id,
      ticker: 'adro',
      name: 'Duplicate Code',
    );
    expect(dup.isFailure, isTrue);
    expect(dup.failureOrNull!.message, contains('already exists'));

    // Exceeds Asset.maxTickerLength -> rejected on both create & update.
    final tooLongCreate = await repo.createAsset(
      ticker: 'VERYLONGTICKER',
      name: 'Too Long',
      assetClass: AssetClass.stock,
      currency: 'USD',
      priceSource: PriceSource.yahoo,
    );
    expect(tooLongCreate.isFailure, isTrue);
    expect(
      tooLongCreate.failureOrNull!.message,
      contains('10 characters or fewer'),
    );

    final tooLongUpdate = await repo.updateAsset(
      assetId: bbca.id,
      ticker: 'VERYLONGTICKER',
      name: 'Too Long',
    );
    expect(tooLongUpdate.isFailure, isTrue);
    expect(
      tooLongUpdate.failureOrNull!.message,
      contains('10 characters or fewer'),
    );
  });

  test('AssetCodeSuggester produces deterministic <=10 char codes', () {
    final goldCode = AssetCodeSuggester.suggest(
      assetClass: AssetClass.commodity,
      name: 'Antam Gold 5g',
    );
    expect(goldCode, 'GOLD-ANTAM');
    expect(goldCode.length, lessThanOrEqualTo(Asset.maxTickerLength));

    final depDupCode = AssetCodeSuggester.suggest(
      assetClass: AssetClass.deposito,
      name: 'BCA Deposito 3M',
      existingCodes: ['DEP-BCA-DE'],
    );
    expect(depDupCode, 'DEP-BCA-2');
    expect(depDupCode.length, lessThanOrEqualTo(Asset.maxTickerLength));

    final mfCode = AssetCodeSuggester.suggest(
      assetClass: AssetClass.mutualFund,
      name: 'Sucorinvest Money Market',
    );
    expect(mfCode, 'MF-SUCORIN');
    expect(mfCode.length, lessThanOrEqualTo(Asset.maxTickerLength));
  });

  test(
      'createAsset and updateAsset persist unitLabel, interestRateBps, and maturityDate for Gold & Deposito',
      () async {
    final maturity = DateTime.utc(2027, 6, 15);
    final deposito = (await repo.createAsset(
      ticker: 'DEP-BCA',
      name: 'BCA Deposito',
      assetClass: AssetClass.deposito,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      initialPrice: Decimal.one,
      isManualOverride: true,
      interestRateBps: 450,
      maturityDate: maturity,
    ))
        .valueOrNull!;

    expect(deposito.assetClass, AssetClass.deposito);
    expect(deposito.isPrincipalBased, isTrue);
    expect(deposito.interestRateBps, 450);
    expect(deposito.maturityDate, maturity);

    final updated = (await repo.updateAsset(
      assetId: deposito.id,
      ticker: 'DEP-BCA-6M',
      name: 'BCA Deposito 6M',
      interestRateBps: 525,
      clearMaturityDate: true,
    ))
        .valueOrNull!;

    expect(updated.ticker, 'DEP-BCA-6M');
    expect(updated.interestRateBps, 525);
    expect(updated.maturityDate, isNull);

    final gold = (await repo.createAsset(
      ticker: 'GOLD-ANTAM',
      name: 'Antam Gold',
      assetClass: AssetClass.commodity,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      initialPrice: Decimal.fromInt(1600000),
      isManualOverride: true,
      unitLabel: 'g',
    ))
        .valueOrNull!;

    expect(gold.isWeightOrNav, isTrue);
    expect(gold.effectiveUnitLabel, 'g');

    // Reclassify an existing Stock -> Gold/Commodity and Deposito -> Stock.
    final legacyAsset = (await repo.createAsset(
      ticker: 'ANTM-OLD',
      name: 'Antam Legacy',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(1600000),
    ))
        .valueOrNull!;

    final convertedToGold = (await repo.updateAsset(
      assetId: legacyAsset.id,
      ticker: 'ANTM-OLD',
      name: 'Antam Legacy',
      assetClass: AssetClass.commodity,
      unitLabel: 'g',
    ))
        .valueOrNull!;
    expect(convertedToGold.assetClass, AssetClass.commodity);
    expect(convertedToGold.priceSource, PriceSource.manual);
    expect(convertedToGold.isManualOverride, isTrue);
    expect(convertedToGold.unitLabel, 'g');

    final revertedToStock = (await repo.updateAsset(
      assetId: legacyAsset.id,
      ticker: 'ANTM-OLD',
      name: 'Antam Legacy',
      assetClass: AssetClass.stock,
      clearUnitLabel: true,
    ))
        .valueOrNull!;
    expect(revertedToStock.assetClass, AssetClass.stock);
    expect(revertedToStock.priceSource, PriceSource.yahoo);
    expect(revertedToStock.isManualOverride, isFalse);
    expect(revertedToStock.unitLabel, isNull);
    expect(revertedToStock.lastPriceAt, isNull);

    // Changing SPY quote currency from IDR -> USD keeps it auto-synced and resets lastPriceAt.
    final spyWrongCur = (await repo.createAsset(
      ticker: 'SPY',
      name: 'SPDR S&P 500 ETF',
      assetClass: AssetClass.etf,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(700),
    ))
        .valueOrNull!;
    expect(spyWrongCur.lastPriceAt, isNotNull);

    final spyFixed = (await repo.updateAsset(
      assetId: spyWrongCur.id,
      ticker: 'SPY',
      name: 'SPDR S&P 500 ETF',
      currency: 'USD',
    ))
        .valueOrNull!;
    expect(spyFixed.currency, 'USD');
    // Without cached FX, cached IDR price resets to 0 instead of reading as 700 USD.
    expect(spyFixed.lastPrice, Decimal.zero);
    expect(spyFixed.lastPriceAt, isNull);

    // With cached FX, changing Market currency converts lastPrice accurately.
    await db.into(db.fxRates).insert(
          FxRatesCompanion.insert(
            baseCurrency: 'USD',
            quoteCurrency: 'IDR',
            rate: Decimal.fromInt(16000),
            source: 'frankfurter',
            fetchedAt: DateTime.utc(2026, 12, 18),
          ),
        );
    final idxToUs = (await repo.createAsset(
      ticker: 'SPUS',
      name: 'SP Funds S&P 500 Sharia ETF',
      assetClass: AssetClass.etf,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.fromInt(1000000),
    ))
        .valueOrNull!;
    final convertedToUs = (await repo.updateAsset(
      assetId: idxToUs.id,
      ticker: 'SPUS',
      name: 'SP Funds S&P 500 Sharia ETF',
      currency: 'USD',
    ))
        .valueOrNull!;
    expect(convertedToUs.currency, 'USD');
    expect(convertedToUs.lastPrice, Decimal.parse('62.5'));
    expect(convertedToUs.lastPriceAt, isNull);

    // Changing Asset Type without passing currency preserves SGD currency.
    final sgxAsset = (await repo.createAsset(
      ticker: 'ES3.SI',
      name: 'SPDR STI ETF',
      assetClass: AssetClass.stock,
      currency: 'SGD',
      priceSource: PriceSource.yahoo,
      initialPrice: Decimal.parse('3.65'),
    ))
        .valueOrNull!;
    final sgxReclassified = (await repo.updateAsset(
      assetId: sgxAsset.id,
      ticker: 'ES3.SI',
      name: 'SPDR STI ETF',
      assetClass: AssetClass.etf,
    ))
        .valueOrNull!;
    expect(sgxReclassified.assetClass, AssetClass.etf);
    expect(sgxReclassified.currency, 'SGD');
  });

  test(
      'deleteAsset removes unused assets and blocks deletion when in use by holdings, trades, or recurring workflows',
      () async {
    final now = DateTime.utc(2026, 12, 19);
    final unused = (await repo.createAsset(
      ticker: 'GOTO',
      name: 'GoTo Gojek Tokopedia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
    ))
        .valueOrNull!;
    final heldAsset = (await repo.createAsset(
      ticker: 'BBCA',
      name: 'Bank Central Asia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
    ))
        .valueOrNull!;
    final recAsset = (await repo.createAsset(
      ticker: 'SPY',
      name: 'SPDR S&P 500 ETF',
      assetClass: AssetClass.etf,
      currency: 'USD',
      priceSource: PriceSource.yahoo,
    ))
        .valueOrNull!;

    // Seed account, category, holding position, and recurring rule referencing assets.
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc-1',
            name: 'RDN BCA',
            accountType: 'investment',
            currency: 'IDR',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: 'cat-1',
            name: 'Stocks',
            categoryType: 'investment',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.assetLotsOrPositions).insert(
          AssetLotsOrPositionsCompanion.insert(
            id: 'pos-1',
            accountId: 'acc-1',
            categoryId: 'cat-1',
            assetId: heldAsset.id,
            currency: 'IDR',
            updatedAt: now,
          ),
        );
    await db.into(db.recurringWorkflows).insert(
          RecurringWorkflowsCompanion.insert(
            id: 'wf-1',
            title: 'Monthly SPY DCA',
            frequency: 'monthly',
            startDate: now,
            nextRunAt: Value(now),
            executionBehavior: 'auto_post',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.recurringWorkflowSteps).insert(
          RecurringWorkflowStepsCompanion.insert(
            id: 'step-1',
            workflowId: 'wf-1',
            stepType: 'asset_buy',
            assetId: Value(recAsset.id),
          ),
        );

    final impacts = await repo.watchAllDeletionImpacts().first;
    expect(impacts[unused.id], isNull);
    expect(impacts[heldAsset.id]!.positionCount, 1);
    expect(impacts[recAsset.id]!.recurringStepCount, 1);

    // Deleting referenced assets must fail with ValidationFailure.
    final deleteHeld = await repo.deleteAsset(heldAsset.id);
    expect(deleteHeld.isFailure, isTrue);
    expect(deleteHeld.failureOrNull!.message, contains('holding record'));

    final deleteRec = await repo.deleteAsset(recAsset.id);
    expect(deleteRec.isFailure, isTrue);
    expect(deleteRec.failureOrNull!.message, contains('recurring step'));

    // Deleting unused asset succeeds cleanly.
    final deleteUnused = await repo.deleteAsset(unused.id);
    expect(deleteUnused.isSuccess, isTrue);
    expect((await repo.getAssetById(unused.id)).valueOrNull, isNull);
  });

  test('enforces max 10 characters on ticker creation, updates, and suggester',
      () async {
    final tooLongCreate = await repo.createAsset(
      ticker: 'ABCDEFGHIJK',
      name: 'Eleven Char Code',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
    );
    expect(tooLongCreate.isFailure, isTrue);
    expect(tooLongCreate.failureOrNull!.message, contains('10 characters'));

    final exactTen = (await repo.createAsset(
      ticker: 'ABCDEFGHIJ',
      name: 'Ten Char Code',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.yahoo,
    ))
        .valueOrNull!;
    expect(exactTen.ticker, 'ABCDEFGHIJ');

    final tooLongUpdate = await repo.updateAsset(
      assetId: exactTen.id,
      ticker: 'ABCDEFGHIJK',
      name: 'Ten Char Code',
    );
    expect(tooLongUpdate.isFailure, isTrue);
    expect(tooLongUpdate.failureOrNull!.message, contains('10 characters'));

    final suggested = AssetCodeSuggester.suggest(
      assetClass: AssetClass.deposito,
      name: 'BCA Prioritas Platinum 12 Bulan',
    );
    expect(suggested.length, lessThanOrEqualTo(10));
    final suffixed = AssetCodeSuggester.suggest(
      assetClass: AssetClass.deposito,
      name: 'BCA Prioritas Platinum 12 Bulan',
      existingCodes: [suggested],
    );
    expect(suffixed.length, lessThanOrEqualTo(10));
    expect(suffixed, isNot(suggested));
  });
}
