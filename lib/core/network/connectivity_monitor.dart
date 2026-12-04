/// Network connectivity abstraction consumed by `market_sync` in Phase 3.
abstract interface class ConnectivityMonitor {
  Future<bool> get isOnline;
  Stream<bool> get onConnectivityChanged;
}
