import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/database/database_provider.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/network/connectivity_plus_monitor.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/daily_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/analytics/data/repositories/investment_analytics_repository_impl.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/home_shell.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/coingecko_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/frankfurter_fx_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/manual_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/datasources/yahoo_price_provider.dart';
import 'package:moneymanager_mobile/features/market_sync/data/repositories/market_cache_repository_impl.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/price_sync_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final ids = UuidV4Generator();
  final connectivity = ConnectivityPlusMonitor();

  runApp(
    ProviderScope(
      overrides: [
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
        backupRepositoryProvider.overrideWith((ref) {
          return BackupRepositoryImpl(
            BackupDao(
              ref.watch(appDatabaseProvider),
              resolveActiveDbPath: () async {
                final dir = await getApplicationDocumentsDirectory();
                return p.join(dir.path, 'moneymanager.db');
              },
            ),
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
        priceSyncServiceProvider.overrideWith((ref) {
          final service = PriceSyncService(
            connectivityMonitor: connectivity,
            cacheRepository: ref.watch(marketCacheRepositoryProvider),
            priceProviders: [
              YahooPriceProvider(),
              CoinGeckoPriceProvider(),
              const ManualPriceProvider(),
            ],
            fxProvider: FrankfurterFxProvider(),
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

class _MoneyManagerAppState extends ConsumerState<MoneyManagerApp> {
  bool _appliedInitialPrivacy = false;

  @override
  Widget build(BuildContext context) {
    final themePref = ref.watch(themeModeSettingProvider).valueOrNull ?? 'system';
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
      title: 'MoneyManager',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const HomeShell(),
    );
  }
}
