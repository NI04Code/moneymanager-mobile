package com.nishdev.movest

import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.service.notification.NotificationListenerService

/**
 * Re-requests NotificationListenerService binding right after an app update
 * (`MY_PACKAGE_REPLACED`) so production updates keep Auto-Capture connected.
 */
class PackageReplacedReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context?, intent: Intent?) {
    if (context == null || intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
      MovestNotificationListenerService.isReaderEnabled(context) &&
      MovestNotificationListenerService.isNotificationAccessEnabled(context)
    ) {
      try {
        NotificationListenerService.requestRebind(
          ComponentName(context, MovestNotificationListenerService::class.java),
        )
      } catch (_: Exception) {
        // Safe fallback if OEM blocks background rebind until launch.
      }
    }
  }
}
