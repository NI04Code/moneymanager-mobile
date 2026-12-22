import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/backup/data/services/cloud_backup_auto_sync_runner.dart';
import 'package:moneymanager_mobile/features/market_sync/data/repositories/market_cache_repository_impl.dart';
import 'package:moneymanager_mobile/features/recurring/data/repositories/recurring_repository_impl.dart';
import 'package:moneymanager_mobile/features/recurring/data/services/local_recurring_notification_service.dart';
import 'package:moneymanager_mobile/features/recurring/data/services/platform_trusted_clock_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_notification_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_repository.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/trusted_clock_service.dart';

const String _backgroundWorkerChannelName =
    'com.nishdev.movest/background_worker';

@pragma('vm:entry-point')
Future<void> recurringBackgroundEntrypoint() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ok = await RecurringBackgroundRunner.executeInBackgroundIsolate();
  try {
    await const MethodChannel(_backgroundWorkerChannelName).invokeMethod<void>(
      'markBackgroundTaskCompleted',
      <String, Object>{'success': ok},
    );
  } catch (_) {
    // Ignore channel errors if native side already timed out / expired.
  }
}

class RecurringRunReport {
  const RecurringRunReport({
    required this.postedCount,
    required this.dueConfirmationCount,
    this.tamperedReason,
  });

  final int postedCount;
  final int dueConfirmationCount;
  final String? tamperedReason;

  bool get isClockTampered => tamperedReason != null;
}

class RecurringBackgroundRunner {
  static const String periodicTaskUniqueName =
      'com.nishdev.movest.recurring_check';

  static const MethodChannel _channel =
      MethodChannel(_backgroundWorkerChannelName);

  static bool _workerRegistered = false;

  /// Registers the lightweight offline periodic task via first-party Android
  /// WorkManager (`RecurringBackgroundWorker`) and iOS `BGAppRefreshTask`.
  static Future<void> registerBackgroundWorker({
    bool? isSupportedPlatformOverride,
  }) async {
    final supported =
        isSupportedPlatformOverride ?? (Platform.isAndroid || Platform.isIOS);
    if (!supported || _workerRegistered) return;

    final callbackHandle =
        PluginUtilities.getCallbackHandle(recurringBackgroundEntrypoint);
    if (callbackHandle == null) return;

    try {
      await _channel.invokeMethod<void>(
        'registerPeriodicRecurringCheck',
        <String, Object>{
          'callbackHandle': callbackHandle.toRawHandle(),
          'intervalHours': 6,
        },
      );
      _workerRegistered = true;
    } on MissingPluginException {
      // Safe no-op in headless/test runs.
    } on PlatformException {
      // Do not crash app launch if OS worker registration fails.
    }
  }

  /// Verifies monotonic/anchored clock, runs due `auto_post` recurring rules,
  /// fires local notifications when rules post or need confirmation, and
  /// refreshes upcoming scheduled notifications.
  static Future<RecurringRunReport> runVerifiedDueRecurring({
    required TrustedClockService trustedClockService,
    required RecurringRepository recurringRepository,
    required RecurringNotificationService notificationService,
    bool notifyDueConfirmation = true,
  }) async {
    final clockCheck = await trustedClockService.verifyNow();
    if (clockCheck is TrustedClockTampered) {
      return RecurringRunReport(
        postedCount: 0,
        dueConfirmationCount: 0,
        tamperedReason: clockCheck.reason,
      );
    }

    final trustedNowUtc = (clockCheck as TrustedClockOk).trustedNowUtc;
    final asOfLocal = trustedNowUtc.toLocal();

    final postedResult =
        await recurringRepository.runDueAutoPostWorkflows(asOfLocal: asOfLocal);
    final postedCount = postedResult.valueOrNull ?? 0;

    final workflows = await recurringRepository.watchWorkflows().first;
    final dueConfirmations = workflows
        .where(
          (w) =>
              w.executionBehavior == ExecutionBehavior.askConfirmation &&
              w.isDueAsOf(asOfLocal),
        )
        .toList(growable: false);

    if (postedCount > 0) {
      await notificationService.showAutoPostedSummary(
        postedCount: postedCount,
        summaryBody: postedCount == 1
            ? '1 scheduled recurring entry was posted to your ledger.'
            : '$postedCount scheduled recurring entries were posted to your ledger.',
      );
    }

    if (notifyDueConfirmation && dueConfirmations.isNotEmpty) {
      final summary = dueConfirmations.length == 1
          ? '${dueConfirmations.first.title} is ready for confirmation.'
          : '${dueConfirmations.first.title} and ${dueConfirmations.length - 1} more need review.';
      await notificationService.showDueReminder(
        dueCount: dueConfirmations.length,
        titleSummary: summary,
        workflowId: dueConfirmations.first.id,
      );
    }

    await notificationService.rescheduleUpcomingNotifications(
      workflows,
      nowLocal: asOfLocal,
    );

    return RecurringRunReport(
      postedCount: postedCount,
      dueConfirmationCount: dueConfirmations.length,
    );
  }

  /// Entrypoint used by [recurringBackgroundEntrypoint] inside a detached
  /// background isolate without Riverpod.
  static Future<bool> executeInBackgroundIsolate() async {
    final db = AppDatabase(openPersistentConnection());
    try {
      final cacheRepo = MarketCacheRepositoryImpl(db.marketCacheDao);
      final clockService = PlatformTrustedClockService(cacheRepo);
      final recurringRepo = RecurringRepositoryImpl(
        db.recurringDao,
        UuidV4Generator(),
      );
      final notifications = LocalRecurringNotificationService();
      await notifications.initialize();

      await runVerifiedDueRecurring(
        trustedClockService: clockService,
        recurringRepository: recurringRepo,
        notificationService: notifications,
      );
      await CloudBackupAutoSyncRunner.runIfDueInBackgroundIsolate(db);
      return true;
    } catch (_) {
      return true;
    } finally {
      await db.close();
    }
  }
}
