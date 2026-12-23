package com.nishdev.movest

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import android.service.notification.NotificationListenerService
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
  private var autoCaptureChannel: MethodChannel? = null
  private var pendingSharedText: String? = null

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    extractIncomingText(intent)
  }

  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    setIntent(intent)
    if (extractIncomingText(intent)) {
      autoCaptureChannel?.invokeMethod("onSharedTextAvailable", null)
    }
  }

  private fun extractIncomingText(intent: Intent?): Boolean {
    if (intent == null) return false
    var found: String? = null
    if (intent.action == Intent.ACTION_SEND && intent.type == "text/plain") {
      found = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
    } else if (intent.action == Intent.ACTION_VIEW && intent.data != null) {
      val uri = intent.data
      if (uri?.scheme == "movest" && uri.host == "capture") {
        found = uri.getQueryParameter("text")?.trim()
      }
    }
    if (!found.isNullOrEmpty()) {
      pendingSharedText = found
      return true
    }
    return false
  }

  private fun isNotificationAccessEnabled(): Boolean =
    MovestNotificationListenerService.isNotificationAccessEnabled(this)

  private fun isIgnoringBatteryOptimizations(): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
    val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return false
    return pm.isIgnoringBatteryOptimizations(packageName)
  }

  private fun ensureListenerBoundIfPermitted() {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
      MovestNotificationListenerService.isReaderEnabled(applicationContext) &&
      isNotificationAccessEnabled() &&
      !MovestNotificationListenerService.isBound
    ) {
      try {
        NotificationListenerService.requestRebind(
          ComponentName(this, MovestNotificationListenerService::class.java),
        )
      } catch (_: Exception) {
        // Safe fallback if OEM temporarily defers rebind.
      }
    }
  }

  private fun buildListenerDiagnostics(): Map<String, Any?> {
    return mapOf(
      "permissionEnabled" to isNotificationAccessEnabled(),
      "serviceBound" to MovestNotificationListenerService.isBound,
      "readerEnabled" to MovestNotificationListenerService.isReaderEnabled(applicationContext),
      "ignoringBatteryOptimizations" to isIgnoringBatteryOptimizations(),
      "pendingQueueCount" to MovestNotificationListenerService.pendingEventCount(applicationContext),
    )
  }

  private fun canResolveIntent(intent: Intent): Boolean {
    return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      packageManager.resolveActivity(
        intent,
        PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_DEFAULT_ONLY.toLong()),
      ) != null
    } else {
      @Suppress("DEPRECATION")
      packageManager.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY) != null
    }
  }

  private fun openAutostartSettingsScreen(): Boolean {
    val oemIntents = listOf(
      Intent("miui.intent.action.OP_AUTO_START").apply {
        addCategory(Intent.CATEGORY_DEFAULT)
      },
      Intent().setComponent(
        ComponentName(
          "com.miui.securitycenter",
          "com.miui.permcenter.autostart.AutoStartManagementActivity",
        ),
      ),
      Intent().setComponent(
        ComponentName(
          "com.coloros.safecenter",
          "com.coloros.safecenter.permission.startup.StartupAppListActivity",
        ),
      ),
      Intent().setComponent(
        ComponentName(
          "com.oplus.safecenter",
          "com.oplus.safecenter.permission.startup.StartupAppListActivity",
        ),
      ),
      Intent().setComponent(
        ComponentName(
          "com.iqoo.secure",
          "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity",
        ),
      ),
      Intent().setComponent(
        ComponentName(
          "com.vivo.permissionmanager",
          "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
        ),
      ),
      Intent().setComponent(
        ComponentName(
          "com.huawei.systemmanager",
          "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
        ),
      ),
    )
    for (candidate in oemIntents) {
      candidate.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      if (canResolveIntent(candidate)) {
        try {
          startActivity(candidate)
          return true
        } catch (_: Exception) {
          // Try next OEM candidate or App Details fallback.
        }
      }
    }
    openAppDetailsSettings()
    return false
  }

  private fun openBatteryOptimizationSettingsScreen() {
    val batteryIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
      addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
    if (canResolveIntent(batteryIntent)) {
      try {
        startActivity(batteryIntent)
        return
      } catch (_: Exception) {
        // Fallback to App Details below.
      }
    }
    openAppDetailsSettings()
  }

  private fun openAppDetailsSettings() {
    val detailsIntent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
      data = Uri.fromParts("package", packageName, null)
      addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    }
    try {
      startActivity(detailsIntent)
    } catch (_: Exception) {
      // Safe no-op on restricted profiles.
    }
  }

  override fun onResume() {
    super.onResume()
    ensureListenerBoundIfPermitted()
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    ensureListenerBoundIfPermitted()
    val messenger = flutterEngine.dartExecutor.binaryMessenger

    MethodChannel(
      messenger,
      "com.nishdev.movest/clock",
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

    val captureChannel = MethodChannel(messenger, AUTO_CAPTURE_CHANNEL)
    autoCaptureChannel = captureChannel
    activeCaptureChannel = captureChannel
    captureChannel.setMethodCallHandler { call, result ->
      when (call.method) {
        "isNotificationAccessEnabled" ->
          result.success(isNotificationAccessEnabled())
        "getListenerDiagnostics" ->
          result.success(buildListenerDiagnostics())
        "reconnectAndScanNotifications" -> {
          ensureListenerBoundIfPermitted()
          if (MovestNotificationListenerService.isBound &&
            MovestNotificationListenerService.isReaderEnabled(applicationContext)
          ) {
            MovestNotificationListenerService.sweepNow()
          }
          result.success(buildListenerDiagnostics())
        }
        "setReaderEnabled" -> {
          val enabled = call.argument<Boolean>("enabled") ?: true
          MovestNotificationListenerService.setReaderEnabled(applicationContext, enabled)
          if (enabled) {
            ensureListenerBoundIfPermitted()
            if (MovestNotificationListenerService.isBound) {
              MovestNotificationListenerService.sweepNow()
            }
          }
          result.success(buildListenerDiagnostics())
        }
        "openAutostartSettings" ->
          result.success(openAutostartSettingsScreen())
        "openBatterySettings" -> {
          openBatteryOptimizationSettingsScreen()
          result.success(null)
        }
        "openNotificationAccessSettings" -> {
          val settingsIntent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
          settingsIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
          startActivity(settingsIntent)
          result.success(null)
        }
        "drainPendingNotifications" -> {
          if (!MovestNotificationListenerService.isReaderEnabled(applicationContext)) {
            result.success(emptyList<Map<String, Any>>())
          } else {
            ensureListenerBoundIfPermitted()
            if (MovestNotificationListenerService.isBound) {
              MovestNotificationListenerService.sweepNow()
            }
            result.success(MovestNotificationListenerService.drainEvents(applicationContext))
          }
        }
        "consumePendingSharedText" -> {
          val next = pendingSharedText
          pendingSharedText = null
          result.success(next)
        }
        else -> result.notImplemented()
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

  override fun onDestroy() {
    if (activeCaptureChannel === autoCaptureChannel) {
      activeCaptureChannel = null
    }
    autoCaptureChannel = null
    super.onDestroy()
  }

  companion object {
    private const val AUTO_CAPTURE_CHANNEL = "com.nishdev.movest/auto_capture"
    @Volatile
    private var activeCaptureChannel: MethodChannel? = null

    fun notifyCaptureAvailable() {
      val channel = activeCaptureChannel ?: return
      Handler(Looper.getMainLooper()).post {
        channel.invokeMethod("onPendingNotificationsAvailable", null)
      }
    }
  }
}
