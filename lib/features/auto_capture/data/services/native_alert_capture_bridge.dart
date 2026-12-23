import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/repositories/auto_capture_repository.dart';

class MethodChannelAlertCaptureBridge implements AlertCaptureBridge {
  MethodChannelAlertCaptureBridge({MethodChannel? channel})
      : _channel = channel ??
            const MethodChannel('com.nishdev.movest/auto_capture') {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  final MethodChannel _channel;
  void Function()? _onIncoming;

  @override
  bool get supportsBackgroundListener => !kIsWeb && Platform.isAndroid;

  @override
  void setIncomingCallback(void Function()? onIncoming) {
    _onIncoming = onIncoming;
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method == 'onPendingNotificationsAvailable' ||
        call.method == 'onSharedTextAvailable') {
      _onIncoming?.call();
    }
  }

  @override
  Future<bool> isNotificationAccessEnabled() async {
    if (!supportsBackgroundListener) return false;
    try {
      final enabled =
          await _channel.invokeMethod<bool>('isNotificationAccessEnabled');
      return enabled ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<CaptureListenerDiagnostics> getListenerDiagnostics() async {
    if (!supportsBackgroundListener) {
      return const CaptureListenerDiagnostics();
    }
    try {
      final map =
          await _channel.invokeMapMethod<String, Object?>('getListenerDiagnostics');
      return _mapDiagnostics(map);
    } on MissingPluginException {
      return const CaptureListenerDiagnostics();
    }
  }

  @override
  Future<CaptureListenerDiagnostics> reconnectAndScanNotifications() async {
    if (!supportsBackgroundListener) {
      return const CaptureListenerDiagnostics();
    }
    try {
      final map = await _channel.invokeMapMethod<String, Object?>(
        'reconnectAndScanNotifications',
      );
      return _mapDiagnostics(map);
    } on MissingPluginException {
      return const CaptureListenerDiagnostics();
    }
  }

  @override
  Future<CaptureListenerDiagnostics> setReaderEnabled(bool enabled) async {
    if (!supportsBackgroundListener) {
      return const CaptureListenerDiagnostics();
    }
    try {
      final map = await _channel.invokeMapMethod<String, Object?>(
        'setReaderEnabled',
        <String, Object?>{'enabled': enabled},
      );
      return _mapDiagnostics(map);
    } on MissingPluginException {
      return const CaptureListenerDiagnostics();
    }
  }

  @override
  Future<bool> openAutostartSettings() async {
    if (!supportsBackgroundListener) return false;
    try {
      final opened = await _channel.invokeMethod<bool>('openAutostartSettings');
      return opened ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openBatterySettings() async {
    if (!supportsBackgroundListener) return;
    try {
      await _channel.invokeMethod<void>('openBatterySettings');
    } on MissingPluginException {
      // Safe no-op in headless/test environments.
    }
  }

  CaptureListenerDiagnostics _mapDiagnostics(Map<String, Object?>? map) {
    if (map == null) return const CaptureListenerDiagnostics();
    return CaptureListenerDiagnostics(
      permissionEnabled: map['permissionEnabled'] == true,
      serviceBound: map['serviceBound'] == true,
      readerEnabled: map['readerEnabled'] != false,
      ignoringBatteryOptimizations:
          map['ignoringBatteryOptimizations'] != false,
      pendingQueueCount: map['pendingQueueCount'] is int
          ? map['pendingQueueCount']! as int
          : int.tryParse('${map['pendingQueueCount']}') ?? 0,
    );
  }

  @override
  Future<void> openNotificationAccessSettings() async {
    if (!supportsBackgroundListener) return;
    try {
      await _channel.invokeMethod<void>('openNotificationAccessSettings');
    } on MissingPluginException {
      // Safe no-op in headless/test environments.
    }
  }

  @override
  Future<List<RawIncomingAlert>> drainPendingNotifications() async {
    if (!supportsBackgroundListener) return const [];
    try {
      final rawList =
          await _channel.invokeMethod<List<Object?>>('drainPendingNotifications');
      if (rawList == null || rawList.isEmpty) return const [];

      final parsed = <RawIncomingAlert>[];
      for (final item in rawList) {
        if (item is! Map) continue;
        final rawText = (item['rawText'] ?? '').toString().trim();
        if (rawText.isEmpty) continue;
        final ms = item['receivedAtMs'] is int
            ? item['receivedAtMs'] as int
            : int.tryParse('${item['receivedAtMs']}') ??
                DateTime.now().toUtc().millisecondsSinceEpoch;
        parsed.add(
          RawIncomingAlert(
            nativeEventId: item['id']?.toString(),
            sourceType: CaptureSourceType.androidNotification,
            packageName: item['packageName']?.toString(),
            appTitle: item['appTitle']?.toString(),
            rawText: rawText,
            receivedAt: DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
          ),
        );
      }
      return parsed;
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<String?> consumePendingSharedText() async {
    try {
      final text =
          await _channel.invokeMethod<String>('consumePendingSharedText');
      final trimmed = text?.trim();
      return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
    } on MissingPluginException {
      return null;
    }
  }
}
