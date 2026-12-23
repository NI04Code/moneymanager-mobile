import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';

abstract interface class AutoCaptureRepository {
  Stream<List<CapturedNotification>> watchPendingCaptures();
  Stream<int> watchPendingCaptureCount();
  Stream<List<CaptureAccountRule>> watchAccountRules();
  Stream<List<CaptureCategoryRule>> watchCategoryRules();

  Future<Result<List<CaptureAccountRule>, Failure>> listActiveAccountRules();
  Future<Result<List<CaptureCategoryRule>, Failure>> listActiveCategoryRules();

  Future<Result<CaptureAccountRule, Failure>> saveAccountRule({
    required String aliasPattern,
    required CaptureMatchTarget matchTarget,
    required String accountId,
    int priority = 0,
  });

  Future<Result<void, Failure>> deleteAccountRule(String id);

  Future<Result<CaptureCategoryRule, Failure>> saveCategoryRule({
    required String keywordPattern,
    required String categoryId,
    int priority = 0,
  });

  Future<Result<void, Failure>> deleteCategoryRule(String id);

  Future<Result<bool, Failure>> existsRecentDuplicate({
    required String dedupKey,
    required DateTime windowStartUtc,
  });

  Future<Result<List<CapturedNotification>, Failure>> listRecentByAmount({
    required int amountMinor,
    required String currency,
    required DateTime windowStartUtc,
  });

  Future<Result<CapturedNotification, Failure>> enqueueCapture({
    required RawIncomingAlert raw,
    required ParsedAlertDraft parsed,
    CaptureStatus status = CaptureStatus.pending,
    String? postedTransactionId,
    String? fromAccountId,
  });

  Future<Result<void, Failure>> markCapturePosted({
    required String captureId,
    required String transactionId,
    String? matchedAccountId,
    String? matchedCategoryId,
    String? fromAccountId,
    CapturedTxType? finalTxType,
  });

  Future<Result<void, Failure>> markCaptureIgnored(String captureId);
}

abstract final class AutoCaptureSettingsKeys {
  static const String autoPostEnabled = 'auto_capture_auto_post_enabled';
  static const String readerEnabled = 'auto_capture_reader_enabled';
  static const String backgroundPromptDismissed =
      'auto_capture_bg_prompt_dismissed';
}

/// Pure-Dart platform bridge contract for background notification capture
/// (Android) and shared alert text handoff (Android + iOS).
abstract interface class AlertCaptureBridge {
  bool get supportsBackgroundListener;
  Future<bool> isNotificationAccessEnabled();
  Future<CaptureListenerDiagnostics> getListenerDiagnostics();
  Future<CaptureListenerDiagnostics> reconnectAndScanNotifications();
  Future<CaptureListenerDiagnostics> setReaderEnabled(bool enabled);
  Future<bool> openAutostartSettings();
  Future<void> openBatterySettings();
  Future<void> openNotificationAccessSettings();
  Future<List<RawIncomingAlert>> drainPendingNotifications();
  Future<String?> consumePendingSharedText();
  void setIncomingCallback(void Function()? onIncoming);
}
