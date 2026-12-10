package com.example.moneymanager_mobile

import android.os.SystemClock
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger

    MethodChannel(
      messenger,
      "com.example.moneymanager_mobile/clock",
    ).setMethodCallHandler { call, result ->
      if (call.method == "getMonotonicClock") {
        val elapsedMs = SystemClock.elapsedRealtime()
        val bootCount = try {
          Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, 0)
        } catch (_: Exception) {
          0
        }
        result.success(
          mapOf(
            "elapsedMs" to elapsedMs,
            "bootCount" to bootCount,
          ),
        )
      } else {
        result.notImplemented()
      }
    }

    MethodChannel(
      messenger,
      RecurringBackgroundWorker.CHANNEL_NAME,
    ).setMethodCallHandler { call, result ->
      when (call.method) {
        "registerPeriodicRecurringCheck" -> {
          val handle = call.argument<Number>("callbackHandle")?.toLong() ?: -1L
          val intervalHours = call.argument<Number>("intervalHours")?.toLong() ?: 6L
          if (handle <= 0L) {
            result.error("invalid_args", "Missing valid callbackHandle", null)
          } else {
            RecurringBackgroundWorker.schedulePeriodic(
              applicationContext,
              handle,
              intervalHours,
            )
            result.success(null)
          }
        }
        "markBackgroundTaskCompleted" -> result.success(null)
        else -> result.notImplemented()
      }
    }
  }
}
