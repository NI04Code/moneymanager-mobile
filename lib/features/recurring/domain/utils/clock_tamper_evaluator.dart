import 'dart:math' as math;

import 'package:moneymanager_mobile/features/recurring/domain/repositories/trusted_clock_service.dart';

class ClockAnchorSnapshot {
  const ClockAnchorSnapshot({
    this.lastWallMs,
    this.lastElapsedMs,
    this.lastBootCount,
    this.serverWallMs,
    this.serverElapsedMs,
    this.serverBootCount,
  });

  final int? lastWallMs;
  final int? lastElapsedMs;
  final int? lastBootCount;
  final int? serverWallMs;
  final int? serverElapsedMs;
  final int? serverBootCount;
}

class ClockEvaluationOutcome {
  const ClockEvaluationOutcome({
    required this.result,
    this.updatedAnchor,
  });

  final TrustedClockCheckResult result;
  final ClockAnchorSnapshot? updatedAnchor;
}

/// Pure-Dart evaluator detecting manual backward & same-boot forward clock
/// jumps when [bypassChecks] is false (`!kDebugMode`).
abstract final class ClockTamperEvaluator {
  static const int backwardToleranceMs = 5 * 60 * 1000; // 5 min
  static const int driftToleranceMs = 15 * 60 * 1000; // 15 min

  static ClockEvaluationOutcome evaluate({
    required bool bypassChecks,
    required DateTime wallNowUtc,
    required ClockAnchorSnapshot anchor,
    int? currentElapsedMs,
    int? currentBootCount,
  }) {
    final normalizedWall = wallNowUtc.toUtc();
    if (bypassChecks) {
      return ClockEvaluationOutcome(
        result: TrustedClockOk(normalizedWall),
      );
    }

    final wallMs = normalizedWall.millisecondsSinceEpoch;

    // 1. Guard backward jumps relative to last verified wall clock or HTTP server anchor.
    if (anchor.lastWallMs != null &&
        wallMs < anchor.lastWallMs! - backwardToleranceMs) {
      return ClockEvaluationOutcome(
        result: TrustedClockTampered(
          wallNowUtc: normalizedWall,
          reason:
              'Device clock appears set earlier than last verified time. Restore automatic date & time to resume recurring automation.',
        ),
      );
    }
    if (anchor.serverWallMs != null &&
        wallMs < anchor.serverWallMs! - backwardToleranceMs) {
      return ClockEvaluationOutcome(
        result: TrustedClockTampered(
          wallNowUtc: normalizedWall,
          reason:
              'Device clock is behind last verified network time. Restore automatic date & time or reconnect briefly.',
        ),
      );
    }

    // 2. Same-boot monotonic uptime check against persisted local anchor.
    if (_isSameBootWithUptime(
      currentElapsedMs: currentElapsedMs,
      currentBootCount: currentBootCount,
      prevElapsedMs: anchor.lastElapsedMs,
      prevBootCount: anchor.lastBootCount,
    )) {
      final wallDelta = wallMs - anchor.lastWallMs!;
      final elapsedDelta = currentElapsedMs! - anchor.lastElapsedMs!;
      if ((wallDelta - elapsedDelta).abs() > driftToleranceMs) {
        return ClockEvaluationOutcome(
          result: TrustedClockTampered(
            wallNowUtc: normalizedWall,
            reason:
                'Manual device date/time jump detected while offline. Restore automatic date & time or reconnect briefly.',
          ),
        );
      }
    }

    // 3. Same-boot monotonic uptime check against opportunistic HTTP server anchor.
    if (_isSameBootWithUptime(
          currentElapsedMs: currentElapsedMs,
          currentBootCount: currentBootCount,
          prevElapsedMs: anchor.serverElapsedMs,
          prevBootCount: anchor.serverBootCount,
        ) &&
        anchor.serverWallMs != null) {
      final wallDelta = wallMs - anchor.serverWallMs!;
      final elapsedDelta = currentElapsedMs! - anchor.serverElapsedMs!;
      if ((wallDelta - elapsedDelta).abs() > driftToleranceMs) {
        return ClockEvaluationOutcome(
          result: TrustedClockTampered(
            wallNowUtc: normalizedWall,
            reason:
                'Device clock diverged from last online timestamp without matching elapsed uptime.',
          ),
        );
      }
    }

    final nextLastWall =
        anchor.lastWallMs == null ? wallMs : math.max(anchor.lastWallMs!, wallMs);
    return ClockEvaluationOutcome(
      result: TrustedClockOk(normalizedWall),
      updatedAnchor: ClockAnchorSnapshot(
        lastWallMs: nextLastWall,
        lastElapsedMs: currentElapsedMs ?? anchor.lastElapsedMs,
        lastBootCount: currentBootCount ?? anchor.lastBootCount,
        serverWallMs: anchor.serverWallMs,
        serverElapsedMs: anchor.serverElapsedMs,
        serverBootCount: anchor.serverBootCount,
      ),
    );
  }

  static bool _isSameBootWithUptime({
    required int? currentElapsedMs,
    required int? currentBootCount,
    required int? prevElapsedMs,
    required int? prevBootCount,
  }) {
    if (currentElapsedMs == null || prevElapsedMs == null) return false;
    if (currentElapsedMs < prevElapsedMs) return false;
    if (currentBootCount != null &&
        prevBootCount != null &&
        currentBootCount != prevBootCount) {
      return false;
    }
    return true;
  }
}
