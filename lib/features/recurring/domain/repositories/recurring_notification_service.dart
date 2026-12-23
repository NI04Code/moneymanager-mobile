import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';

abstract final class RecurringNotificationAction {
  static const String actionPostNow = 'post_due_now';
  static const String payloadDuePrefix = 'recurring_due:';
  static const String payloadSummary = 'recurring_summary';
  static const String payloadAutoCaptureInbox = 'auto_capture_inbox';
}

typedef RecurringNotificationResponseCallback = void Function(
  String? payload,
  String? actionId,
);

/// Pure-Dart contract for scheduling and showing offline recurring workflow
/// notifications without pulling UI or plugin types into domain/usecases.
abstract interface class RecurringNotificationService {
  Future<void> initialize({
    RecurringNotificationResponseCallback? onResponse,
  });

  Future<({String? payload, String? actionId})?> takeLaunchResponse();

  Future<void> requestPermissionsIfNeeded();

  Future<void> rescheduleUpcomingNotifications(
    List<RecurringWorkflow> workflows, {
    DateTime? nowLocal,
  });

  Future<void> showAutoPostedSummary({
    required int postedCount,
    required String summaryBody,
  });

  Future<void> showDueReminder({
    required int dueCount,
    required String titleSummary,
    String? workflowId,
  });

  Future<void> showAutoCaptureAlert({
    required int pendingCount,
    required int autoPostedCount,
    required String summaryBody,
  });
}
