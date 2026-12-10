import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/trusted_clock_service.dart';
import 'package:moneymanager_mobile/features/recurring/domain/utils/clock_tamper_evaluator.dart';

class PlatformTrustedClockService implements TrustedClockService {
  PlatformTrustedClockService(
    this._cacheRepo, {
    bool? bypassChecks,
    MethodChannel? channel,
  })  : _bypassChecks = bypassChecks ?? kDebugMode,
        _channel =
            channel ?? const MethodChannel('com.example.moneymanager_mobile/clock');

  final MarketCacheRepository _cacheRepo;
  final bool _bypassChecks;
  final MethodChannel _channel;

  static const _keyLastWallMs = 'clock_anchor_last_wall_ms';
  static const _keyLastElapsedMs = 'clock_anchor_last_elapsed_ms';
  static const _keyLastBootCount = 'clock_anchor_last_boot_count';
  static const _keyServerWallMs = 'clock_anchor_server_wall_ms';
  static const _keyServerElapsedMs = 'clock_anchor_server_elapsed_ms';
  static const _keyServerBootCount = 'clock_anchor_server_boot_count';

  @override
  Future<TrustedClockCheckResult> verifyNow({
    DateTime? wallNowUtcOverride,
  }) async {
    final wallNow = (wallNowUtcOverride ?? DateTime.now()).toUtc();
    if (_bypassChecks) {
      return TrustedClockOk(wallNow);
    }

    final mono = await _readMonotonicReading();
    final anchor = await _loadAnchor();
    final outcome = ClockTamperEvaluator.evaluate(
      bypassChecks: false,
      wallNowUtc: wallNow,
      anchor: anchor,
      currentElapsedMs: mono.elapsedMs,
      currentBootCount: mono.bootCount,
    );

    if (outcome.updatedAnchor != null) {
      await _saveAnchor(outcome.updatedAnchor!);
    }
    return outcome.result;
  }

  @override
  Future<void> recordServerTime(DateTime serverUtc) async {
    final normalized = serverUtc.toUtc();
    final mono = await _readMonotonicReading();
    final wallMs = normalized.millisecondsSinceEpoch;
    await _cacheRepo.setSetting(_keyServerWallMs, '$wallMs');
    await _cacheRepo.setSetting(_keyLastWallMs, '$wallMs');
    if (mono.elapsedMs != null) {
      await _cacheRepo.setSetting(_keyServerElapsedMs, '${mono.elapsedMs}');
      await _cacheRepo.setSetting(_keyLastElapsedMs, '${mono.elapsedMs}');
    }
    if (mono.bootCount != null) {
      await _cacheRepo.setSetting(_keyServerBootCount, '${mono.bootCount}');
      await _cacheRepo.setSetting(_keyLastBootCount, '${mono.bootCount}');
    }
  }

  Future<({int? elapsedMs, int? bootCount})> _readMonotonicReading() async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'getMonotonicClock',
      );
      if (raw == null) return (elapsedMs: null, bootCount: null);
      final elapsed = (raw['elapsedMs'] as num?)?.toInt();
      final boot = (raw['bootCount'] as num?)?.toInt();
      return (elapsedMs: elapsed, bootCount: boot);
    } on MissingPluginException {
      return (elapsedMs: null, bootCount: null);
    } on PlatformException {
      return (elapsedMs: null, bootCount: null);
    } catch (_) {
      return (elapsedMs: null, bootCount: null);
    }
  }

  Future<int?> _readIntSetting(String key) async {
    final raw = await _cacheRepo.watchSetting(key).first;
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  Future<ClockAnchorSnapshot> _loadAnchor() async {
    return ClockAnchorSnapshot(
      lastWallMs: await _readIntSetting(_keyLastWallMs),
      lastElapsedMs: await _readIntSetting(_keyLastElapsedMs),
      lastBootCount: await _readIntSetting(_keyLastBootCount),
      serverWallMs: await _readIntSetting(_keyServerWallMs),
      serverElapsedMs: await _readIntSetting(_keyServerElapsedMs),
      serverBootCount: await _readIntSetting(_keyServerBootCount),
    );
  }

  Future<void> _saveAnchor(ClockAnchorSnapshot anchor) async {
    if (anchor.lastWallMs != null) {
      await _cacheRepo.setSetting(_keyLastWallMs, '${anchor.lastWallMs}');
    }
    if (anchor.lastElapsedMs != null) {
      await _cacheRepo.setSetting(_keyLastElapsedMs, '${anchor.lastElapsedMs}');
    }
    if (anchor.lastBootCount != null) {
      await _cacheRepo.setSetting(_keyLastBootCount, '${anchor.lastBootCount}');
    }
  }
}
