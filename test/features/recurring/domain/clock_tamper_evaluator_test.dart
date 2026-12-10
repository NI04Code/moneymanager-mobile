import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/recurring/data/services/recurring_background_runner.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_notification_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_repository.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/trusted_clock_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/utils/clock_tamper_evaluator.dart';

class _MockTrustedClockService extends Mock implements TrustedClockService {}

class _MockRecurringRepository extends Mock implements RecurringRepository {}

class _MockNotificationService extends Mock
    implements RecurringNotificationService {}

void main() {
  group('ClockTamperEvaluator', () {
    final t0 = DateTime.utc(2026, 12, 10, 8, 0, 0);

    test('debug bypass allows backward and forward clock jumps cleanly', () {
      final anchor = ClockAnchorSnapshot(
        lastWallMs: t0.millisecondsSinceEpoch,
        lastElapsedMs: 100000,
        lastBootCount: 3,
        serverWallMs: t0.millisecondsSinceEpoch,
      );

      final jumpedBack = ClockTamperEvaluator.evaluate(
        bypassChecks: true,
        wallNowUtc: t0.subtract(const Duration(days: 10)),
        anchor: anchor,
        currentElapsedMs: 120000,
        currentBootCount: 3,
      );
      expect(jumpedBack.result, isA<TrustedClockOk>());

      final jumpedForward = ClockTamperEvaluator.evaluate(
        bypassChecks: true,
        wallNowUtc: t0.add(const Duration(days: 45)),
        anchor: anchor,
        currentElapsedMs: 120000,
        currentBootCount: 3,
      );
      expect(jumpedForward.result, isA<TrustedClockOk>());
    });

    test('release mode initializes anchor cleanly when none persisted yet', () {
      final outcome = ClockTamperEvaluator.evaluate(
        bypassChecks: false,
        wallNowUtc: t0,
        anchor: const ClockAnchorSnapshot(),
        currentElapsedMs: 50000,
        currentBootCount: 1,
      );
      expect(outcome.result, isA<TrustedClockOk>());
      expect(outcome.updatedAnchor?.lastWallMs, t0.millisecondsSinceEpoch);
      expect(outcome.updatedAnchor?.lastElapsedMs, 50000);
      expect(outcome.updatedAnchor?.lastBootCount, 1);
    });

    test('release mode flags backward jump exceeding 5-minute tolerance', () {
      final anchor = ClockAnchorSnapshot(
        lastWallMs: t0.millisecondsSinceEpoch,
        lastElapsedMs: 100000,
        lastBootCount: 2,
      );
      final outcome = ClockTamperEvaluator.evaluate(
        bypassChecks: false,
        wallNowUtc: t0.subtract(const Duration(minutes: 10)),
        anchor: anchor,
        currentElapsedMs: 110000,
        currentBootCount: 2,
      );
      expect(outcome.result, isA<TrustedClockTampered>());
    });

    test('release mode flags backward jump against HTTP server anchor after reboot', () {
      final anchor = ClockAnchorSnapshot(
        lastWallMs: t0.millisecondsSinceEpoch,
        lastElapsedMs: 500000,
        lastBootCount: 2,
        serverWallMs: t0.millisecondsSinceEpoch,
        serverElapsedMs: 500000,
        serverBootCount: 2,
      );
      final outcome = ClockTamperEvaluator.evaluate(
        bypassChecks: false,
        wallNowUtc: t0.subtract(const Duration(hours: 2)),
        anchor: anchor,
        currentElapsedMs: 20000, // Rebooted
        currentBootCount: 3,
      );
      expect(outcome.result, isA<TrustedClockTampered>());
    });

    test('release mode flags same-boot manual forward clock jump offline', () {
      final anchor = ClockAnchorSnapshot(
        lastWallMs: t0.millisecondsSinceEpoch,
        lastElapsedMs: 100000,
        lastBootCount: 4,
      );
      final outcome = ClockTamperEvaluator.evaluate(
        bypassChecks: false,
        wallNowUtc: t0.add(const Duration(days: 3)),
        anchor: anchor,
        currentElapsedMs: 100000 + const Duration(minutes: 2).inMilliseconds,
        currentBootCount: 4,
      );
      expect(outcome.result, isA<TrustedClockTampered>());
    });

    test('release mode allows normal elapsed progression without drift', () {
      final anchor = ClockAnchorSnapshot(
        lastWallMs: t0.millisecondsSinceEpoch,
        lastElapsedMs: 100000,
        lastBootCount: 4,
      );
      final elapsedStep = const Duration(hours: 6).inMilliseconds;
      final outcome = ClockTamperEvaluator.evaluate(
        bypassChecks: false,
        wallNowUtc: t0.add(const Duration(hours: 6, minutes: 1)),
        anchor: anchor,
        currentElapsedMs: 100000 + elapsedStep,
        currentBootCount: 4,
      );
      expect(outcome.result, isA<TrustedClockOk>());
      expect(
        outcome.updatedAnchor?.lastWallMs,
        t0.add(const Duration(hours: 6, minutes: 1)).millisecondsSinceEpoch,
      );
    });
  });

  group('RecurringBackgroundRunner.runVerifiedDueRecurring', () {
    late _MockTrustedClockService mockClock;
    late _MockRecurringRepository mockRepo;
    late _MockNotificationService mockNotifs;

    setUp(() {
      mockClock = _MockTrustedClockService();
      mockRepo = _MockRecurringRepository();
      mockNotifs = _MockNotificationService();
      when(
        () => mockNotifs.rescheduleUpcomingNotifications(
          any(),
          nowLocal: any(named: 'nowLocal'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockNotifs.showAutoPostedSummary(
          postedCount: any(named: 'postedCount'),
          summaryBody: any(named: 'summaryBody'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockNotifs.showDueReminder(
          dueCount: any(named: 'dueCount'),
          titleSummary: any(named: 'titleSummary'),
          workflowId: any(named: 'workflowId'),
        ),
      ).thenAnswer((_) async {});
    });

    test('pauses auto-post and skips notifications when clock is tampered', () async {
      when(() => mockClock.verifyNow()).thenAnswer(
        (_) async => TrustedClockTampered(
          wallNowUtc: DateTime.utc(2026, 12, 10),
          reason: 'Clock tamper detected',
        ),
      );

      final report = await RecurringBackgroundRunner.runVerifiedDueRecurring(
        trustedClockService: mockClock,
        recurringRepository: mockRepo,
        notificationService: mockNotifs,
      );

      expect(report.isClockTampered, isTrue);
      expect(report.tamperedReason, 'Clock tamper detected');
      expect(report.postedCount, 0);
      verifyNever(
        () => mockRepo.runDueAutoPostWorkflows(asOfLocal: any(named: 'asOfLocal')),
      );
      verifyNever(
        () => mockNotifs.showAutoPostedSummary(
          postedCount: any(named: 'postedCount'),
          summaryBody: any(named: 'summaryBody'),
        ),
      );
    });

    test('runs due auto-posts, shows background alerts, and reschedules', () async {
      final trustedUtc = DateTime.utc(2026, 12, 10, 9, 0);
      final dueAskWorkflow = RecurringWorkflow(
        id: 'wf-rent',
        title: 'Apartment Rent',
        isActive: true,
        frequency: RecurrenceFrequency.monthly,
        intervalCount: 1,
        weekdays: const [],
        dayOfMonth: 10,
        startDate: DateTime.utc(2026, 1, 10),
        executionBehavior: ExecutionBehavior.askConfirmation,
        nextRunAt: DateTime.utc(2026, 12, 10),
        createdAt: trustedUtc,
        updatedAt: trustedUtc,
        steps: const [],
      );

      when(() => mockClock.verifyNow())
          .thenAnswer((_) async => TrustedClockOk(trustedUtc));
      when(() => mockRepo.runDueAutoPostWorkflows(asOfLocal: any(named: 'asOfLocal')))
          .thenAnswer((_) async => const Success(2));
      when(() => mockRepo.watchWorkflows())
          .thenAnswer((_) => Stream.value([dueAskWorkflow]));

      final report = await RecurringBackgroundRunner.runVerifiedDueRecurring(
        trustedClockService: mockClock,
        recurringRepository: mockRepo,
        notificationService: mockNotifs,
        notifyDueConfirmation: true,
      );

      expect(report.isClockTampered, isFalse);
      expect(report.postedCount, 2);
      expect(report.dueConfirmationCount, 1);

      verify(
        () => mockNotifs.showAutoPostedSummary(
          postedCount: 2,
          summaryBody: any(named: 'summaryBody'),
        ),
      ).called(1);
      verify(
        () => mockNotifs.showDueReminder(
          dueCount: 1,
          titleSummary: any(named: 'titleSummary'),
          workflowId: 'wf-rent',
        ),
      ).called(1);
      verify(
        () => mockNotifs.rescheduleUpcomingNotifications(
          [dueAskWorkflow],
          nowLocal: any(named: 'nowLocal'),
        ),
      ).called(1);
    });
  });
}
