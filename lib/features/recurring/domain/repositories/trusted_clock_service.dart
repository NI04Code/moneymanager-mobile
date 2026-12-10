sealed class TrustedClockCheckResult {
  const TrustedClockCheckResult();
}

final class TrustedClockOk extends TrustedClockCheckResult {
  const TrustedClockOk(this.trustedNowUtc);
  final DateTime trustedNowUtc;
}

final class TrustedClockTampered extends TrustedClockCheckResult {
  const TrustedClockTampered({
    required this.wallNowUtc,
    required this.reason,
  });

  final DateTime wallNowUtc;
  final String reason;
}

/// Verifies device wall-clock integrity in release builds (`!kDebugMode`)
/// while allowing manual system date changes in debug builds (`kDebugMode`).
abstract interface class TrustedClockService {
  Future<TrustedClockCheckResult> verifyNow({DateTime? wallNowUtcOverride});

  Future<void> recordServerTime(DateTime serverUtc);
}
