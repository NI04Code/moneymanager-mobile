import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_notification_service.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class LocalRecurringNotificationService implements RecurringNotificationService {
  LocalRecurringNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    bool? isSupportedPlatformOverride,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _isSupportedPlatformOverride = isSupportedPlatformOverride;

  final FlutterLocalNotificationsPlugin _plugin;
  final bool? _isSupportedPlatformOverride;

  bool _initialized = false;
  bool _timezonesInitialized = false;
  RecurringNotificationResponseCallback? _onResponse;
  ({String? payload, String? actionId})? _launchResponse;

  static const _androidNotificationIcon = '@drawable/ic_stat_movest';
  static const _androidNotificationAccent = Color(0xFFB4533C);
  static const _channelIdAutoPosted = 'recurring_auto_posted';
  static const _channelNameAutoPosted = 'Recurring Auto-Post Updates';
  static const _channelIdDueAlerts = 'recurring_due_alerts';
  static const _channelNameDueAlerts = 'Due Recurring Reminders';
  static const _channelIdAutoCapture = 'auto_capture_alerts';
  static const _channelNameAutoCapture = 'Auto-Capture Transaction Alerts';
  static const _darwinCategoryDue = 'recurring_due_category';

  static const int _summaryNotificationId = 9001;
  static const int _dueAlertNotificationId = 9002;
  static const int _autoCaptureNotificationId = 9003;
  static const int _scheduledBaseId = 10000;
  static const int _maxScheduledNotifications = 48;

  bool get _isMobilePlatform =>
      _isSupportedPlatformOverride ?? (Platform.isAndroid || Platform.isIOS);

  @override
  Future<void> initialize({
    RecurringNotificationResponseCallback? onResponse,
  }) async {
    if (onResponse != null) {
      _onResponse = onResponse;
    }
    if (!_isMobilePlatform || _initialized) return;

    _ensureTimezonesInitialized();

    const androidSettings = AndroidInitializationSettings(_androidNotificationIcon);
    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          _darwinCategoryDue,
          actions: [
            DarwinNotificationAction.plain(
              RecurringNotificationAction.actionPostNow,
              'Open & Post',
              options: const {DarwinNotificationActionOption.foreground},
            ),
          ],
        ),
      ],
    );

    try {
      await _plugin.initialize(
        settings: InitializationSettings(
          android: androidSettings,
          iOS: darwinSettings,
        ),
        onDidReceiveNotificationResponse: (response) {
          _onResponse?.call(response.payload, response.actionId);
        },
      );
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details != null &&
          details.didNotificationLaunchApp &&
          details.notificationResponse != null) {
        final r = details.notificationResponse!;
        _launchResponse = (payload: r.payload, actionId: r.actionId);
      }
      _initialized = true;
    } on MissingPluginException {
      // Safe no-op in headless/test environments without native channels.
    } on PlatformException {
      // Safe no-op if platform notification service cannot initialize yet.
    }
  }

  @override
  Future<({String? payload, String? actionId})?> takeLaunchResponse() async {
    final pending = _launchResponse;
    _launchResponse = null;
    return pending;
  }

  @override
  Future<void> requestPermissionsIfNeeded() async {
    if (!_isMobilePlatform) return;
    if (!_initialized) {
      await initialize();
    }
    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();

      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      await iosImpl?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    } on MissingPluginException {
      // Ignore in test environments.
    } on PlatformException {
      // User can still use app normally if notification permission is denied.
    }
  }

  @override
  Future<void> showAutoPostedSummary({
    required int postedCount,
    required String summaryBody,
  }) async {
    if (!_isMobilePlatform || postedCount <= 0) return;
    if (!_initialized) {
      await initialize();
    }
    try {
      await _plugin.show(
        id: _summaryNotificationId,
        title: postedCount == 1
            ? '1 recurring rule auto-posted'
            : '$postedCount recurring rules auto-posted',
        body: summaryBody,
        payload: RecurringNotificationAction.payloadSummary,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdAutoPosted,
            _channelNameAutoPosted,
            channelDescription:
                'Confirmation when scheduled recurring workflows post offline',
            icon: _androidNotificationIcon,
            color: _androidNotificationAccent,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: true,
          ),
        ),
      );
    } on MissingPluginException {
      // Ignore in tests.
    } on PlatformException {
      // Ignore when OS blocks notifications.
    }
  }

  @override
  Future<void> showDueReminder({
    required int dueCount,
    required String titleSummary,
    String? workflowId,
  }) async {
    if (!_isMobilePlatform || dueCount <= 0) return;
    if (!_initialized) {
      await initialize();
    }
    try {
      await _plugin.show(
        id: _dueAlertNotificationId,
        title: dueCount == 1
            ? 'Recurring rule due for review'
            : '$dueCount recurring rules due',
        body: titleSummary,
        payload:
            '${RecurringNotificationAction.payloadDuePrefix}${workflowId ?? ''}',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdDueAlerts,
            _channelNameDueAlerts,
            channelDescription:
                'Reminders when recurring workflows require confirmation',
            icon: _androidNotificationIcon,
            color: _androidNotificationAccent,
            importance: Importance.high,
            priority: Priority.high,
            actions: [
              AndroidNotificationAction(
                RecurringNotificationAction.actionPostNow,
                'Review Due',
                showsUserInterface: true,
              ),
            ],
          ),
          iOS: DarwinNotificationDetails(
            categoryIdentifier: _darwinCategoryDue,
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: true,
          ),
        ),
      );
    } on MissingPluginException {
      // Ignore in tests.
    } on PlatformException {
      // Ignore when OS blocks notifications.
    }
  }

  @override
  Future<void> showAutoCaptureAlert({
    required int pendingCount,
    required int autoPostedCount,
    required String summaryBody,
  }) async {
    final total = pendingCount + autoPostedCount;
    if (!_isMobilePlatform || total <= 0) return;
    if (!_initialized) {
      await initialize();
    }
    final title = pendingCount > 0
        ? (pendingCount == 1
            ? '1 transaction awaiting review'
            : '$pendingCount transactions awaiting review')
        : (autoPostedCount == 1
            ? '1 transaction auto-captured'
            : '$autoPostedCount transactions auto-captured');
    try {
      await _plugin.show(
        id: _autoCaptureNotificationId,
        title: title,
        body: summaryBody,
        payload: RecurringNotificationAction.payloadAutoCaptureInbox,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelIdAutoCapture,
            _channelNameAutoCapture,
            channelDescription:
                'Alerts when Movest captures a transaction notification into Inbox',
            icon: _androidNotificationIcon,
            color: _androidNotificationAccent,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: true,
          ),
        ),
      );
    } on MissingPluginException {
      // Ignore in tests.
    } on PlatformException {
      // Ignore when OS blocks notifications.
    }
  }

  @override
  Future<void> rescheduleUpcomingNotifications(
    List<RecurringWorkflow> workflows, {
    DateTime? nowLocal,
  }) async {
    if (!_isMobilePlatform) return;
    if (!_initialized) {
      await initialize();
    }
    _ensureTimezonesInitialized();

    final referenceLocal = nowLocal ?? DateTime.now();
    final minAllowedUtc =
        referenceLocal.toUtc().add(const Duration(seconds: 15));

    try {
      await _plugin.cancelAllPendingNotifications();

      final candidates = <({
        RecurringWorkflow workflow,
        DateTime fireAtUtc,
      })>[];

      for (final wf in workflows) {
        if (!wf.isActive || wf.nextRunAt == null) continue;
        final next = wf.nextRunAt!;
        // Schedule at 09:00 AM device-local time on the rule's due calendar date.
        final targetLocal = DateTime(next.year, next.month, next.day, 9, 0);
        final fireAtUtc = targetLocal.toUtc();
        if (!fireAtUtc.isAfter(minAllowedUtc)) continue;
        candidates.add((workflow: wf, fireAtUtc: fireAtUtc));
      }

      candidates.sort((a, b) => a.fireAtUtc.compareTo(b.fireAtUtc));

      final count = candidates.length > _maxScheduledNotifications
          ? _maxScheduledNotifications
          : candidates.length;

      for (var i = 0; i < count; i++) {
        final item = candidates[i];
        final wf = item.workflow;
        final isAsk = wf.executionBehavior == ExecutionBehavior.askConfirmation;
        final body = isAsk
            ? '${wf.title} is scheduled today. Tap to review and confirm.'
            : '${wf.title} is scheduled today. Open app anytime to sync offline ledger.';
        final tzFire = tz.TZDateTime.from(item.fireAtUtc, tz.UTC);

        await _plugin.zonedSchedule(
          id: _scheduledBaseId + i,
          scheduledDate: tzFire,
          title: isAsk ? 'Recurring Confirmation Due' : 'Recurring Rule Scheduled',
          body: body,
          payload: '${RecurringNotificationAction.payloadDuePrefix}${wf.id}',
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              isAsk ? _channelIdDueAlerts : _channelIdAutoPosted,
              isAsk ? _channelNameDueAlerts : _channelNameAutoPosted,
              icon: _androidNotificationIcon,
              color: _androidNotificationAccent,
              importance:
                  isAsk ? Importance.high : Importance.defaultImportance,
              priority: isAsk ? Priority.high : Priority.defaultPriority,
              actions: isAsk
                  ? const [
                      AndroidNotificationAction(
                        RecurringNotificationAction.actionPostNow,
                        'Review Due',
                        showsUserInterface: true,
                      ),
                    ]
                  : null,
            ),
            iOS: DarwinNotificationDetails(
              categoryIdentifier: isAsk ? _darwinCategoryDue : null,
              presentAlert: true,
              presentBanner: true,
              presentList: true,
              presentSound: true,
            ),
          ),
        );
      }
    } on MissingPluginException {
      // Ignore in test environments.
    } on PlatformException {
      // Ignore if OS rejects scheduling.
    }
  }

  void _ensureTimezonesInitialized() {
    if (_timezonesInitialized) return;
    tzdata.initializeTimeZones();
    _timezonesInitialized = true;
  }
}
