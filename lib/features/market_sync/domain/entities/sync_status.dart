import 'package:moneymanager_mobile/core/error/failures.dart';

enum MarketSyncState {
  idle,
  syncing,
  offline,
  completed,
  partialFailure,
}

class MarketSyncSummary {
  const MarketSyncSummary({
    required this.state,
    this.pricesUpdated = 0,
    this.fxPairsUpdated = 0,
    this.skippedManualCount = 0,
    this.failures = const [],
    this.syncedAt,
  });

  final MarketSyncState state;
  final int pricesUpdated;
  final int fxPairsUpdated;
  final int skippedManualCount;
  final List<Failure> failures;
  final DateTime? syncedAt;
}
