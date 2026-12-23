import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/config/env_config.dart';
import 'package:moneymanager_mobile/core/database/database_provider.dart';
import 'package:moneymanager_mobile/core/database/local_database_key_service.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/network/connectivity_plus_monitor.dart';
import 'package:moneymanager_mobile/core/security/app_lock_service.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/theme/widgets/app_lock_gate.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/daily_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/investment_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/auto_capture/data/repositories/auto_capture_repository_impl.dart';
import 'package:moneymanager_mobile/features/auto_capture/data/services/native_alert_capture_bridge.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/repositories/auto_capture_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/presentation/screens/capture_inbox_screen.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:moneymanager_mobile/features/backup/data/services/cloud_backup_auto_sync_runner.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/fast_transaction_sheet.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/home_shell.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/coingecko_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/eodhd_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/finnhub_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/frankfurter_fx_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/hybrid_stock_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/manual_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/secure_market_api_key_store.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/twelve_data_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/yahoo_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/repositories/market_cache_repository_impl.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/price_sync_service.dart';
import 'package:moneymanager_mobile/features/recurring/data/repositories/recurring_repository_impl.dart';
import 'package:moneymanager_mobile/features/recurring/data/services/local_recurring_notification_service.dart';
import 'package:moneymanager_mobile/features/recurring/data/services/platform_trusted_clock_service.dart';
import 'package:moneymanager_mobile/features/recurring/data/services/recurring_background_runner.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_notification_service.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/screens/recurring_workflows_screen.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/widgets/pending_due_confirmation_sheet.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await EnvConfig.load();

  final ids = UuidV4Generator();
  final connectivity = ConnectivityPlusMonitor();

  runApp(
    ProviderScope(
      overrides: [
        databaseReloadHandlerProvider.overrideWith(
          (ref) => () => ref.invalidate(appDatabaseProvider),
        ),
        accountRepositoryProvider.overrideWith((ref) {
          return AccountRepositoryImpl(
            ref.watch(appDatabaseProvider).accountDao,
            ids,
          );
        }),
        categoryRepositoryProvider.overrideWith((ref) {
          return CategoryRepositoryImpl(
            ref.watch(appDatabaseProvider).categoryDao,
            ids,
          );
        }),
        ledgerRepositoryProvider.overrideWith((ref) {
          return LedgerRepositoryImpl(
            ref.watch(appDatabaseProvider).ledgerDao,
            ids,
          );
        }),
        investmentRepositoryProvider.overrideWith((ref) {
          return InvestmentRepositoryImpl(
            ref.watch(appDatabaseProvider).investmentDao,
            ids,
          );
        }),
        marketCacheRepositoryProvider.overrideWith((ref) {
          return MarketCacheRepositoryImpl(
            ref.watch(appDatabaseProvider).marketCacheDao,
          );
        }),
        marketApiKeyStoreProvider.overrideWith((ref) {
          return SecureMarketApiKeyStore(
            legacySettingsRepo: ref.watch(marketCacheRepositoryProvider),
          );
        }),
        backupRepositoryProvider.overrideWith((ref) {
          return BackupRepositoryImpl(
            BackupDao(
              ref.watch(appDatabaseProvider),
              resolveActiveDbPath: () async {
                final dir = await getApplicationDocumentsDirectory();
                return p.join(dir.path, 'moneymanager.db');
              },
              resolveTargetDbKey: () =>
                  LocalDatabaseKeyService().ensureDeviceDatabaseKey(),
            ),
          );
        }),
        appLockServiceProvider.overrideWith((ref) => LocalAuthAppLockService()),
        autoCaptureRepositoryProvider.overrideWith((ref) {
          return AutoCaptureRepositoryImpl(
            ref.watch(appDatabaseProvider).autoCaptureDao,
            ids,
          );
        }),
        alertCaptureBridgeProvider.overrideWith((ref) {
          return MethodChannelAlertCaptureBridge();
        }),
        cloudBackupCoordinatorProvider.overrideWith((ref) {
          final db = ref.watch(appDatabaseProvider);
          final backupRepo = ref.watch(backupRepositoryProvider);
          return createCloudBackupCoordinator(
            db: db,
            backupRepository:
                backupRepo is BackupRepositoryImpl ? backupRepo : null,
            connectivityMonitor: connectivity,
          );
        }),
        dailyAnalyticsRepositoryProvider.overrideWith((ref) {
          return DailyAnalyticsRepositoryImpl(
            ref.watch(appDatabaseProvider).segregatedAnalyticsDao,
          );
        }),
        investmentAnalyticsRepositoryProvider.overrideWith((ref) {
          return InvestmentAnalyticsRepositoryImpl(
            ref.watch(appDatabaseProvider).segregatedAnalyticsDao,
          );
        }),
        recurringRepositoryProvider.overrideWith((ref) {
          return RecurringRepositoryImpl(
            ref.watch(appDatabaseProvider).recurringDao,
            ids,
          );
        }),
        trustedClockServiceProvider.overrideWith((ref) {
          return PlatformTrustedClockService(
            ref.watch(marketCacheRepositoryProvider),
          );
        }),
        recurringNotificationServiceProvider.overrideWith((ref) {
          return LocalRecurringNotificationService();
        }),
        priceSyncServiceProvider.overrideWith((ref) {
          void recordServerTime(DateTime serverUtc) {
            unawaited(
              ref.read(trustedClockServiceProvider).recordServerTime(serverUtc),
            );
          }

          final cacheRepo = ref.watch(marketCacheRepositoryProvider);
          final keyStore = ref.watch(marketApiKeyStoreProvider);
          Future<String> Function() keyReader(String settingKey) => () async =>
              EnvConfig.resolveMarketApiKey(
                settingKey,
                savedSetting: await keyStore.readKey(settingKey),
              );

          final finnhub = FinnhubPriceProvider(
            apiKeyProvider: keyReader(MarketApiSettingKeys.finnhubApiKey),
            onServerTime: recordServerTime,
          );
          final twelveData = TwelveDataPriceProvider(
            apiKeyProvider: keyReader(MarketApiSettingKeys.twelveDataApiKey),
            onServerTime: recordServerTime,
          );
          final eodhd = EodhdPriceProvider(
            apiKeyProvider: keyReader(MarketApiSettingKeys.eodhdApiKey),
            onServerTime: recordServerTime,
          );
          final yahoo = YahooPriceProvider(onServerTime: recordServerTime);
          final hybridStock = HybridStockPriceProvider(
            finnhubProvider: finnhub,
            twelveDataProvider: twelveData,
            eodhdProvider: eodhd,
            yahooProvider: yahoo,
          );

          final service = PriceSyncService(
            connectivityMonitor: connectivity,
            cacheRepository: cacheRepo,
            priceProviders: [
              hybridStock,
              finnhub,
              twelveData,
              eodhd,
              CoinGeckoPriceProvider(onServerTime: recordServerTime),
              const ManualPriceProvider(),
            ],
            fxProvider: FrankfurterFxProvider(onServerTime: recordServerTime),
          );
          service.startConnectivityListener();
          ref.onDispose(() {
            unawaited(service.dispose());
          });
          return service;
        }),
      ],
      child: const MoneyManagerApp(),
    ),
  );
}

class MoneyManagerApp extends ConsumerStatefulWidget {
  const MoneyManagerApp({super.key});

  @override
  ConsumerState<MoneyManagerApp> createState() => _MoneyManagerAppState();
}

class _MoneyManagerAppState extends ConsumerState<MoneyManagerApp>
    with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  Timer? _startupSyncTimer;
  bool _appliedInitialPrivacy = false;
  bool _runningRecurringCheck = false;
  bool _runningCloudAutoBackup = false;
  bool _runningCaptureDrain = false;
  bool _pendingCaptureDrainQueued = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bridge = ref.read(alertCaptureBridgeProvider);
      bridge?.setIncomingCallback(() {
        if (mounted) unawaited(_drainIncomingAlerts());
      });
      unawaited(_initializeLaunchNotifications());
      // Defer background network/backup work slightly so initial UI & SQLite
      // hydration render before background sync jobs run.
      _startupSyncTimer = Timer(const Duration(milliseconds: 450), () {
        if (!mounted) return;
        ref.read(priceSyncServiceProvider);
        unawaited(_runDeferredStartupChecks());
      });
    });
  }

  Future<void> _initializeLaunchNotifications() async {
    final notifications = ref.read(recurringNotificationServiceProvider);
    await notifications.initialize(
      onResponse: (payload, actionId) {
        _handleNotificationNavigation(payload, actionId);
      },
    );
    final launch = await notifications.takeLaunchResponse();
    if (launch != null) {
      _handleNotificationNavigation(launch.payload, launch.actionId);
    }
  }

  Future<void> _runDeferredStartupChecks() async {
    final notifications = ref.read(recurringNotificationServiceProvider);
    await notifications.requestPermissionsIfNeeded();
    await RecurringBackgroundRunner.registerBackgroundWorker();
    await _drainIncomingAlerts();
    await _verifyAndProcessRecurring();
    await _syncCloudBackupIfDue();
  }

  Future<void> _verifyAndProcessRecurring() async {
    if (!mounted || _runningRecurringCheck) return;
    _runningRecurringCheck = true;
    try {
      final report = await RecurringBackgroundRunner.runVerifiedDueRecurring(
        trustedClockService: ref.read(trustedClockServiceProvider),
        recurringRepository: ref.read(recurringRepositoryProvider),
        notificationService: ref.read(recurringNotificationServiceProvider),
        notifyDueConfirmation: false,
      );
      if (!mounted) return;
      ref.read(clockTamperWarningProvider.notifier).state =
          report.tamperedReason;
    } finally {
      _runningRecurringCheck = false;
    }
  }

  void _handleNotificationNavigation(String? payload, String? actionId) {
    final ctx = _navKey.currentContext;
    if (!mounted || ctx == null) return;
    if (payload == RecurringNotificationAction.payloadAutoCaptureInbox) {
      if (!CaptureInboxScreen.isCurrentlyOpen) {
        unawaited(
          Navigator.of(ctx).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(
                name: CaptureInboxScreen.routeName,
              ),
              builder: (_) => const CaptureInboxScreen(),
            ),
          ),
        );
      }
      return;
    }
    final due = ref.read(pendingDueWorkflowsProvider);
    if (due.isNotEmpty &&
        (actionId == RecurringNotificationAction.actionPostNow ||
            (payload ?? '')
                .startsWith(RecurringNotificationAction.payloadDuePrefix))) {
      unawaited(
        PendingDueConfirmationSheet.show(ctx, dueWorkflows: due),
      );
      return;
    }
    if ((payload ?? '').isNotEmpty) {
      unawaited(
        Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (_) => const RecurringWorkflowsScreen(),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _startupSyncTimer?.cancel();
    ref.read(alertCaptureBridgeProvider)?.setIncomingCallback(null);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _drainIncomingAlerts() async {
    if (!mounted) return;
    if (_runningCaptureDrain) {
      _pendingCaptureDrainQueued = true;
      return;
    }
    _runningCaptureDrain = true;
    try {
      final bridge = ref.read(alertCaptureBridgeProvider);
      final processor = ref.read(processCapturedAlertUseCaseProvider);
      if (bridge == null || processor == null) return;

      final cacheRepo = ref.read(marketCacheRepositoryProvider);
      final readerRaw = (await cacheRepo.getSetting(
        AutoCaptureSettingsKeys.readerEnabled,
        defaultValue: 'true',
      ))
          .valueOrNull;
      final readerEnabled = readerRaw != 'false';

      final autoPostRaw = (await cacheRepo.getSetting(
        AutoCaptureSettingsKeys.autoPostEnabled,
        defaultValue: 'true',
      ))
          .valueOrNull;
      final autoPostMatched = autoPostRaw != 'false';
      final baseCur = (await cacheRepo.getSetting(
        'base_currency',
        defaultValue: 'IDR',
      ))
          .valueOrNull ??
          'IDR';

      await bridge.setReaderEnabled(readerEnabled);

      final events = readerEnabled
          ? await bridge.drainPendingNotifications()
          : const <RawIncomingAlert>[];
      if (events.isNotEmpty) {
        final summary = await processor.executeBatch(
          events,
          autoPostMatched: autoPostMatched,
          defaultCurrency: baseCur,
        );
        if (!mounted) return;
        if (kDebugMode) {
          if (summary.decisionSummary != null) {
            debugPrint('Auto-capture decision: ${summary.decisionSummary}');
          }
          if (summary.firstError != null) {
            debugPrint('Auto-capture error: ${summary.firstError}');
          }
        }
        if (summary.hasCaptured) {
          await ref
              .read(recurringNotificationServiceProvider)
              .showAutoCaptureAlert(
                pendingCount: summary.inboxAdded,
                autoPostedCount: summary.autoPosted,
                summaryBody: summary.buildNotificationBody(),
              );
        }
      }

      final sharedText = await bridge.consumePendingSharedText();
      if (sharedText != null && mounted) {
        final ctx = _navKey.currentContext;
        if (ctx != null && ctx.mounted) {
          unawaited(
            FastTransactionSheet.show(ctx, initialRawAlertText: sharedText),
          );
        } else {
          await processor.execute(
            RawIncomingAlert(
              sourceType: CaptureSourceType.share,
              rawText: sharedText,
              receivedAt: DateTime.now().toUtc(),
            ),
            autoPostMatched: false,
            defaultCurrency: baseCur,
          );
        }
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('Auto-capture drain failed: $e\n$st');
      }
      // Never block UI startup or resume on notification capture drain failures.
    } finally {
      _runningCaptureDrain = false;
      if (_pendingCaptureDrainQueued && mounted) {
        _pendingCaptureDrainQueued = false;
        unawaited(_drainIncomingAlerts());
      }
    }
  }

  Future<void> _syncCloudBackupIfDue() async {
    if (!mounted || _runningCloudAutoBackup) return;
    _runningCloudAutoBackup = true;
    try {
      final coordinator = ref.read(cloudBackupCoordinatorProvider);
      if (coordinator == null) return;
      await coordinator.restoreSessionOnLaunch();
      await coordinator.syncIfDue(isAutomatic: true);
    } catch (_) {
      // Never block UI startup or resume on background cloud backup failures.
    } finally {
      _runningCloudAutoBackup = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(_drainIncomingAlerts());
      unawaited(_verifyAndProcessRecurring());
      unawaited(_syncCloudBackupIfDue());
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<RecurringWorkflow>>>(
      recurringWorkflowsProvider,
      (_, next) {
        final workflows = next.valueOrNull;
        if (workflows != null) {
          unawaited(
            ref
                .read(recurringNotificationServiceProvider)
                .rescheduleUpcomingNotifications(workflows),
          );
        }
      },
    );

    final themeAsync = ref.watch(themeModeSettingProvider);
    final themePref = themeAsync.valueOrNull ?? 'system';
    final hideDefaultAsync = ref.watch(hideBalancesDefaultProvider);
    if (!_appliedInitialPrivacy && hideDefaultAsync.hasValue) {
      _appliedInitialPrivacy = true;
      final defaultHidden = hideDefaultAsync.valueOrNull ?? false;
      if (defaultHidden) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(privacyModeProvider.notifier).state = true;
        });
      }
    }

    final themeMode = switch (themePref) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    return MaterialApp(
      navigatorKey: _navKey,
      title: 'Movest',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final overlayStyle = (isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarDividerColor: Colors.transparent,
          systemNavigationBarContrastEnforced: false,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: AppLockGate(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      home: const HomeShell(),
    );
  }
}
