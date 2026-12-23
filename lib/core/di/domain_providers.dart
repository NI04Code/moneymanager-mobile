import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/security/app_lock_service.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/accounts/domain/repositories/account_repository.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/daily_analytics_repository.dart';
import 'package:moneymanager_mobile/features/analytics/domain/repositories/investment_analytics_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/repositories/auto_capture_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/usecases/auto_capture_usecases.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/domain/usecases/backup_usecases.dart';
import 'package:moneymanager_mobile/features/backup/domain/usecases/cloud_backup_usecases.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_ledger_item.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/repositories/category_repository.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';
import 'package:moneymanager_mobile/features/investments/domain/repositories/investment_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_account_transfer_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_asset_buy_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_asset_sell_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_balance_adjustment_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_category_reallocation_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_deposit_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_dividend_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_withdrawal_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/transaction_crud_usecases.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_api_key_store.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/batch_manual_price_update_usecase.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/price_sync_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_notification_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_repository.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/trusted_clock_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/usecases/recurring_usecases.dart';

// ---- Repository & Service Contracts (overridden in main.dart) ----

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final ledgerRepositoryProvider = Provider<LedgerRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final investmentRepositoryProvider = Provider<InvestmentRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final marketCacheRepositoryProvider = Provider<MarketCacheRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final marketApiKeyStoreProvider = Provider<MarketApiKeyStore>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final backupRepositoryProvider = Provider<BackupRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

/// Nullable so legacy headless/widget tests that do not configure Google Drive
/// keep rendering cleanly without an unoverridden `UnimplementedError`.
final cloudBackupCoordinatorProvider = Provider<CloudBackupCoordinator?>(
  (ref) => null,
);

/// Nullable so legacy tests without App Lock platform plugins render cleanly.
final appLockServiceProvider = Provider<AppLockService?>(
  (ref) => null,
);

/// Nullable so legacy headless/widget tests without capture overrides render cleanly.
final autoCaptureRepositoryProvider = Provider<AutoCaptureRepository?>(
  (ref) => null,
);

/// Nullable so legacy headless/widget tests without capture platform channels render cleanly.
final alertCaptureBridgeProvider = Provider<AlertCaptureBridge?>(
  (ref) => null,
);

final priceSyncServiceProvider = Provider<PriceSyncService>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final dailyAnalyticsRepositoryProvider = Provider<DailyAnalyticsRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final investmentAnalyticsRepositoryProvider =
    Provider<InvestmentAnalyticsRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final recurringRepositoryProvider = Provider<RecurringRepository>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final trustedClockServiceProvider = Provider<TrustedClockService>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

final recurringNotificationServiceProvider =
    Provider<RecurringNotificationService>(
  (ref) => throw UnimplementedError('Override in ProviderScope'),
);

/// Non-null when release clock verification detected a manual clock tamper
/// and paused automatic recurring execution.
final clockTamperWarningProvider = StateProvider<String?>((ref) => null);

// ---- Pure-Domain UseCases ----

final recordDepositUseCaseProvider = Provider(
  (ref) => RecordDepositUseCase(ref.watch(ledgerRepositoryProvider)),
);
final recordWithdrawalUseCaseProvider = Provider(
  (ref) => RecordWithdrawalUseCase(ref.watch(ledgerRepositoryProvider)),
);
final recordAccountTransferUseCaseProvider = Provider(
  (ref) => RecordAccountTransferUseCase(ref.watch(ledgerRepositoryProvider)),
);
final recordCategoryReallocationUseCaseProvider = Provider(
  (ref) => RecordCategoryReallocationUseCase(ref.watch(ledgerRepositoryProvider)),
);
final recordAssetBuyUseCaseProvider = Provider(
  (ref) => RecordAssetBuyUseCase(ref.watch(ledgerRepositoryProvider)),
);
final recordAssetSellUseCaseProvider = Provider(
  (ref) => RecordAssetSellUseCase(
    ref.watch(ledgerRepositoryProvider),
    ref.watch(investmentRepositoryProvider),
  ),
);
final recordDividendUseCaseProvider = Provider(
  (ref) => RecordDividendUseCase(ref.watch(ledgerRepositoryProvider)),
);
final recordBalanceAdjustmentUseCaseProvider = Provider(
  (ref) => RecordBalanceAdjustmentUseCase(ref.watch(ledgerRepositoryProvider)),
);
final updateTransactionUseCaseProvider = Provider(
  (ref) => UpdateTransactionUseCase(ref.watch(ledgerRepositoryProvider)),
);
final deleteTransactionUseCaseProvider = Provider(
  (ref) => DeleteTransactionUseCase(ref.watch(ledgerRepositoryProvider)),
);
final batchManualPriceUpdateUseCaseProvider = Provider(
  (ref) => BatchManualPriceUpdateUseCase(ref.watch(marketCacheRepositoryProvider)),
);
final exportEncryptedBackupUseCaseProvider = Provider(
  (ref) => ExportEncryptedBackupUseCase(ref.watch(backupRepositoryProvider)),
);
final importEncryptedBackupUseCaseProvider = Provider(
  (ref) => ImportEncryptedBackupUseCase(ref.watch(backupRepositoryProvider)),
);
final databaseReloadHandlerProvider = Provider<void Function()>(
  (_) => () {},
);
final exportLedgerCsvUseCaseProvider = Provider(
  (ref) => ExportLedgerCsvUseCase(ref.watch(backupRepositoryProvider)),
);
final exportLedgerJsonUseCaseProvider = Provider(
  (ref) => ExportLedgerJsonUseCase(ref.watch(backupRepositoryProvider)),
);
final saveRecurringWorkflowUseCaseProvider = Provider(
  (ref) => SaveRecurringWorkflowUseCase(ref.watch(recurringRepositoryProvider)),
);
final executeRecurringWorkflowUseCaseProvider = Provider(
  (ref) =>
      ExecuteRecurringWorkflowUseCase(ref.watch(recurringRepositoryProvider)),
);

final processCapturedAlertUseCaseProvider =
    Provider<ProcessCapturedAlertUseCase?>((ref) {
  final repo = ref.watch(autoCaptureRepositoryProvider);
  if (repo == null) return null;
  return ProcessCapturedAlertUseCase(
    captureRepository: repo,
    accountRepository: ref.watch(accountRepositoryProvider),
    recordWithdrawal: ref.watch(recordWithdrawalUseCaseProvider),
    recordDeposit: ref.watch(recordDepositUseCaseProvider),
  );
});

final approveCapturedNotificationUseCaseProvider =
    Provider<ApproveCapturedNotificationUseCase?>((ref) {
  final repo = ref.watch(autoCaptureRepositoryProvider);
  if (repo == null) return null;
  return ApproveCapturedNotificationUseCase(
    captureRepository: repo,
    recordWithdrawal: ref.watch(recordWithdrawalUseCaseProvider),
    recordDeposit: ref.watch(recordDepositUseCaseProvider),
    recordTransfer: ref.watch(recordAccountTransferUseCaseProvider),
  );
});

// ---- Reactive Streams for Presentation ----

final baseCurrencyProvider = StreamProvider<String>((ref) {
  return ref.watch(marketCacheRepositoryProvider).watchBaseCurrency();
});

final themeModeSettingProvider = StreamProvider<String>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting('theme_mode', defaultValue: 'system');
});

final hideBalancesDefaultProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting('hide_balances_default', defaultValue: 'false')
      .map((v) => v == 'true');
});

final appLockEnabledProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(AppLockSettingsKeys.appLockEnabled, defaultValue: 'false')
      .map((v) => v == 'true');
});

final lastBackupAtProvider = StreamProvider<String>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting('last_backup_at', defaultValue: '');
});

final cloudBackupEmailProvider = StreamProvider<String>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(CloudBackupSettingsKeys.email, defaultValue: '');
});

final cloudBackupDisplayNameProvider = StreamProvider<String>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(CloudBackupSettingsKeys.displayName, defaultValue: '');
});

final cloudBackupFrequencyProvider =
    StreamProvider<CloudBackupFrequency>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(
        CloudBackupSettingsKeys.frequency,
        defaultValue: CloudBackupFrequency.off.storageValue,
      )
      .map(CloudBackupFrequency.fromStorage);
});

final cloudBackupWifiOnlyProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(CloudBackupSettingsKeys.wifiOnly, defaultValue: 'true')
      .map((v) => v != 'false');
});

final cloudBackupLastAtProvider = StreamProvider<String>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(CloudBackupSettingsKeys.lastSyncAt, defaultValue: '');
});

final cloudBackupLastSizeProvider = StreamProvider<String>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(CloudBackupSettingsKeys.lastSizeBytes, defaultValue: '');
});

final cloudBackupLastErrorProvider = StreamProvider<String>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(CloudBackupSettingsKeys.lastError, defaultValue: '');
});

final accountsWithBalancesProvider =
    StreamProvider<List<AccountWithBalance>>((ref) {
  return ref.watch(accountRepositoryProvider).watchAccountsWithBalances();
});

final archivedAccountsWithBalancesProvider =
    StreamProvider<List<AccountWithBalance>>((ref) {
  return ref
      .watch(accountRepositoryProvider)
      .watchAccountsWithBalances(includeArchived: true)
      .map(
        (items) => items
            .where((e) => e.account.isArchived)
            .toList(growable: false),
      );
});

final allCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref.watch(categoryRepositoryProvider).watchAllCategories();
});

final allAssetsProvider = StreamProvider<List<Asset>>((ref) {
  return ref.watch(investmentRepositoryProvider).watchAllAssets();
});

final assetDeletionImpactsProvider =
    StreamProvider<Map<String, AssetDeletionImpact>>((ref) {
  return ref.watch(investmentRepositoryProvider).watchAllDeletionImpacts();
});

final allFxRatesProvider = StreamProvider<List<FxRate>>((ref) {
  return ref.watch(marketCacheRepositoryProvider).watchAllFxRates();
});

final accountCashBalanceFamily =
    FutureProvider.autoDispose.family<int, String>((ref, accountId) async {
  ref.watch(accountsWithBalancesProvider);
  final res =
      await ref.watch(ledgerRepositoryProvider).getAccountCashBalanceMinor(
            accountId,
          );
  return res.valueOrNull ?? 0;
});

/// Reactively looks up the held unit count for an Option A
/// `(accountId, categoryId, assetId)` tuple. Returns `Decimal.zero` when no
/// open position exists, or `null` while loading / unavailable.
final assetPositionUnitsFamily = FutureProvider.autoDispose.family<
    Decimal?, ({String accountId, String categoryId, String assetId})>(
  (ref, key) async {
    ref.watch(accountsWithBalancesProvider);
    try {
      final res = await ref.watch(investmentRepositoryProvider).getPosition(
            accountId: key.accountId,
            categoryId: key.categoryId,
            assetId: key.assetId,
          );
      if (res.isSuccess) {
        return res.valueOrNull?.unitsHeld ?? Decimal.zero;
      }
      return null;
    } catch (_) {
      return null;
    }
  },
);

final splitTemplatesProvider = StreamProvider<List<SplitTemplate>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchSplitTemplates();
});

final recentTransactionsProvider =
    StreamProvider<List<LedgerTransaction>>((ref) {
  return ref.watch(ledgerRepositoryProvider).watchRecentTransactions(limit: 50);
});

final marketSyncStatusProvider = StreamProvider<MarketSyncSummary>((ref) async* {
  final service = ref.watch(priceSyncServiceProvider);
  yield service.latestSummary;
  yield* service.statusStream;
});

final rootCategoryRollupsProvider = StreamProvider<List<CategoryRollup>>((ref) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  return ref
      .watch(categoryRepositoryProvider)
      .watchRootCategoryRollups(baseCurrency: baseCurrency);
});

final categoryRollupFamily =
    StreamProvider.family<CategoryRollup, String>((ref, categoryId) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  return ref
      .watch(categoryRepositoryProvider)
      .watchCategoryRollup(categoryId, baseCurrency: baseCurrency);
});

final childCategoryRollupsFamily =
    StreamProvider.family<List<CategoryRollup>, String>((ref, parentId) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  return ref
      .watch(categoryRepositoryProvider)
      .watchChildCategoryRollups(parentId, baseCurrency: baseCurrency);
});

final holdingsInSubtreeFamily =
    StreamProvider.family<List<AssetHoldingSummary>, String>((ref, categoryId) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  return ref
      .watch(investmentRepositoryProvider)
      .watchHoldingsInCategorySubtree(categoryId, baseCurrency: baseCurrency);
});

final monthlyCashFlowProvider = StreamProvider<CashFlowSummary>((ref) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  final now = DateTime.now();
  final monthStart = DateTime(now.year, now.month, 1).toUtc();
  final nextMonthStart = DateTime(now.year, now.month + 1, 1).toUtc();
  return ref.watch(ledgerRepositoryProvider).watchCashFlowSummary(
        from: monthStart,
        to: nextMonthStart,
        baseCurrency: baseCurrency,
      );
});

final dailyCashFlowPeriodFamily = StreamProvider.family<DailyCashFlowSummary,
    ({DateTime monthStart, String? accountId})>((ref, args) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  return ref.watch(ledgerRepositoryProvider).watchDailyCashFlowSummary(
        monthStart: args.monthStart,
        baseCurrency: baseCurrency,
        accountId: args.accountId,
      );
});

final frequentExpenseCategoriesProvider = StreamProvider<List<Category>>((ref) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchFrequentExpenseCategories(limit: 6);
});

final categoryFolderLedgerFamily =
    StreamProvider.family<List<CategoryLedgerItem>, String>((ref, categoryId) {
  return ref
      .watch(categoryRepositoryProvider)
      .watchAggregatedFolderLedger(categoryId);
});

final categoryMonthlyTransactionsFamily =
    StreamProvider.family<List<LedgerTransaction>, String>((ref, categoryId) {
  final now = DateTime.now();
  final monthStart = DateTime(now.year, now.month, 1).toUtc();
  final nextMonthStart = DateTime(now.year, now.month + 1, 1).toUtc();
  return ref.watch(ledgerRepositoryProvider).watchTransactions(
        from: monthStart,
        to: nextMonthStart,
        categoryId: categoryId,
        limit: 100,
      );
});

final dailyAnalyticsFamily = StreamProvider.family<DailyAnalyticsSummary,
    ({int? monthsBack, int? daysBack})>((ref, args) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  return ref.watch(dailyAnalyticsRepositoryProvider).watchDailyAnalytics(
        monthsBack: args.monthsBack,
        daysBack: args.daysBack,
        baseCurrency: baseCurrency,
      );
});

final investmentAnalyticsFamily = StreamProvider.family<
    InvestmentAnalyticsSummary, ({int? monthsBack, int? daysBack})>((ref, args) {
  final baseCurrency =
      ref.watch(baseCurrencyProvider.select((a) => a.valueOrNull ?? 'IDR'));
  return ref
      .watch(investmentAnalyticsRepositoryProvider)
      .watchInvestmentAnalytics(
        monthsBack: args.monthsBack,
        daysBack: args.daysBack,
        baseCurrency: baseCurrency,
      );
});

final recurringWorkflowsProvider = StreamProvider<List<RecurringWorkflow>>((ref) {
  return ref.watch(recurringRepositoryProvider).watchWorkflows();
});

/// Due `ask_confirmation` rules (or failed `auto_post` rules) needing attention.
final pendingDueWorkflowsProvider = Provider<List<RecurringWorkflow>>((ref) {
  final all =
      ref.watch(recurringWorkflowsProvider).valueOrNull ?? const [];
  final now = DateTime.now();
  return all
      .where(
        (w) =>
            w.isDueAsOf(now) &&
            (w.executionBehavior == ExecutionBehavior.askConfirmation ||
                (w.lastError != null && w.lastError!.isNotEmpty)),
      )
      .toList(growable: false);
});

final pendingCapturesProvider =
    StreamProvider<List<CapturedNotification>>((ref) {
  final repo = ref.watch(autoCaptureRepositoryProvider);
  if (repo == null) return Stream.value(const <CapturedNotification>[]);
  return repo.watchPendingCaptures();
});

final pendingCaptureCountProvider = StreamProvider<int>((ref) {
  final repo = ref.watch(autoCaptureRepositoryProvider);
  if (repo == null) return Stream.value(0);
  return repo.watchPendingCaptureCount();
});

final captureAccountRulesProvider =
    StreamProvider<List<CaptureAccountRule>>((ref) {
  final repo = ref.watch(autoCaptureRepositoryProvider);
  if (repo == null) return Stream.value(const <CaptureAccountRule>[]);
  return repo.watchAccountRules();
});

final captureCategoryRulesProvider =
    StreamProvider<List<CaptureCategoryRule>>((ref) {
  final repo = ref.watch(autoCaptureRepositoryProvider);
  if (repo == null) return Stream.value(const <CaptureCategoryRule>[]);
  return repo.watchCategoryRules();
});

final autoCaptureAutoPostEnabledProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(
        AutoCaptureSettingsKeys.autoPostEnabled,
        defaultValue: 'true',
      )
      .map((v) => v != 'false');
});

final autoCaptureReaderEnabledProvider = StreamProvider<bool>((ref) {
  return ref
      .watch(marketCacheRepositoryProvider)
      .watchSetting(
        AutoCaptureSettingsKeys.readerEnabled,
        defaultValue: 'true',
      )
      .map((v) => v != 'false');
});
