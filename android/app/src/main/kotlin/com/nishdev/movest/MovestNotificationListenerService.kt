package com.nishdev.movest

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.pm.ApplicationInfo
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

class MovestNotificationListenerService : NotificationListenerService() {
  override fun onListenerConnected() {
    super.onListenerConnected()
    isBound = true
    activeInstance = this
    if (isReaderEnabled(applicationContext)) {
      sweepActiveInternal()
    }
  }

  override fun onListenerDisconnected() {
    isBound = false
    if (activeInstance === this) {
      activeInstance = null
    }
    super.onListenerDisconnected()
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
      isReaderEnabled(applicationContext) &&
      isNotificationAccessEnabled(applicationContext)
    ) {
      val now = System.currentTimeMillis()
      if (now - lastDisconnectRebindMs > 5000L) {
        lastDisconnectRebindMs = now
        try {
          requestRebind(
            ComponentName(
              applicationContext,
              MovestNotificationListenerService::class.java,
            ),
          )
        } catch (_: Exception) {
          // OEM may defer rebind until app opens or Autostart is allowed.
        }
      }
    }
  }

  override fun onNotificationPosted(sbn: StatusBarNotification?) {
    if (sbn == null) return
    if (!isReaderEnabled(applicationContext)) return
    handleStatusBarNotification(sbn)
  }

  private fun sweepActiveInternal() {
    if (!isReaderEnabled(applicationContext)) return
    try {
      val current = activeNotifications ?: return
      for (sbn in current) {
        handleStatusBarNotification(sbn)
      }
    } catch (_: Exception) {
      // Ignore if OEM blocks activeNotifications lookup before user unlock.
    }
  }

  @Suppress("DEPRECATION")
  private fun extractMessageBundles(extras: Bundle): Array<Bundle>? {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
      return extras.getParcelableArray(Notification.EXTRA_MESSAGES, Bundle::class.java)
    }
    val raw = extras.getParcelableArray(Notification.EXTRA_MESSAGES) ?: return null
    return raw.mapNotNull { it as? Bundle }.toTypedArray()
  }

  private fun handleStatusBarNotification(sbn: StatusBarNotification) {
    val pkg = sbn.packageName ?: return
    if (pkg == applicationContext.packageName) return
    if (pkg == "android" || pkg == "com.android.systemui") return

    val notification = sbn.notification ?: return
    if ((notification.flags and Notification.FLAG_ONGOING_EVENT) != 0) return
    if ((notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return

    val extras = notification.extras ?: return
    val title = (
      extras.getCharSequence(Notification.EXTRA_TITLE_BIG)
        ?: extras.getCharSequence(Notification.EXTRA_TITLE)
    )?.toString()?.trim().orEmpty()
    val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim().orEmpty()
    val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim().orEmpty()
    val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.trim().orEmpty()
    val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
      ?.mapNotNull { it?.toString()?.trim() }
      ?.filter { it.isNotEmpty() }
      ?.joinToString(" ")
      .orEmpty()
    val messagingTexts = extractMessageBundles(extras)
      ?.mapNotNull { bundle ->
        val msgText = bundle.getCharSequence("text")?.toString()?.trim().orEmpty()
        val sender = bundle.getCharSequence("sender")?.toString()?.trim().orEmpty()
        when {
          msgText.isEmpty() -> null
          sender.isNotEmpty() && !msgText.contains(sender) -> "$sender: $msgText"
          else -> msgText
        }
      }
      ?.joinToString(" ")
      .orEmpty()

    val bodyParts = linkedSetOf<String>()
    if (bigText.isNotEmpty()) bodyParts.add(bigText)
    if (messagingTexts.isNotEmpty()) bodyParts.add(messagingTexts)
    if (text.isNotEmpty() && !bigText.contains(text) && !messagingTexts.contains(text)) {
      bodyParts.add(text)
    }
    if (textLines.isNotEmpty() && !bigText.contains(textLines)) bodyParts.add(textLines)
    if (subText.isNotEmpty() && !bigText.contains(subText)) bodyParts.add(subText)

    val combinedBody = bodyParts.joinToString(" ").trim()
    if (combinedBody.isEmpty() && title.isEmpty()) return

    debugLog(
      applicationContext,
      "Received alert from=$pkg title=\"$title\" body=\"$combinedBody\"",
    )

    val eventKey = "${sbn.key}|${sbn.postTime}|$title|$combinedBody"
    if (!markNativeSeenIfNew(applicationContext, eventKey)) return

    val eventObj = JSONObject().apply {
      put("id", UUID.randomUUID().toString())
      put("packageName", pkg)
      put("appTitle", title)
      put("rawText", if (combinedBody.isNotEmpty()) combinedBody else title)
      put("receivedAtMs", sbn.postTime)
    }

    enqueueEvent(applicationContext, eventObj)
    MainActivity.notifyCaptureAvailable()
  }

  companion object {
    @Volatile
    var isBound: Boolean = false
      private set

    @Volatile
    private var activeInstance: MovestNotificationListenerService? = null

    @Volatile
    private var lastDisconnectRebindMs: Long = 0L

    private const val PREFS_NAME = "movest_auto_capture"
    private const val KEY_EVENTS = "pending_events"
    private const val KEY_SEEN_IDS = "seen_event_keys"
    private const val KEY_READER_ENABLED = "reader_enabled"
    private const val MAX_QUEUED = 100
    private const val MAX_SEEN = 120
    private val lock = Any()

    private fun debugLog(context: Context, message: String) {
      val isDebuggable = (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
      if (isDebuggable) {
        Log.d("MovestAutoCapture", message)
      }
    }

    fun isNotificationAccessEnabled(context: Context): Boolean {
      val flat = Settings.Secure.getString(
        context.contentResolver,
        "enabled_notification_listeners",
      ) ?: return false
      val expected = ComponentName(
        context,
        MovestNotificationListenerService::class.java,
      ).flattenToString()
      return flat.split(':').any { it.trim() == expected }
    }

    fun isReaderEnabled(context: Context): Boolean {
      val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
      return prefs.getBoolean(KEY_READER_ENABLED, true)
    }

    fun setReaderEnabled(context: Context, enabled: Boolean) {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putBoolean(KEY_READER_ENABLED, enabled).commit()
        if (!enabled) {
          prefs.edit().remove(KEY_EVENTS).commit()
        }
      }
    }

    fun sweepNow() {
      activeInstance?.sweepActiveInternal()
    }

    fun pendingEventCount(context: Context): Int {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_EVENTS, "[]") ?: "[]"
        return try {
          JSONArray(raw).length()
        } catch (_: Exception) {
          0
        }
      }
    }

    private fun markNativeSeenIfNew(context: Context, key: String): Boolean {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_SEEN_IDS, "[]") ?: "[]"
        val arr = try {
          JSONArray(raw)
        } catch (_: Exception) {
          JSONArray()
        }
        for (i in 0 until arr.length()) {
          if (arr.optString(i) == key) return false
        }
        arr.put(key)
        val trimmed = JSONArray()
        val start = (arr.length() - MAX_SEEN).coerceAtLeast(0)
        for (i in start until arr.length()) {
          trimmed.put(arr.get(i))
        }
        prefs.edit().putString(KEY_SEEN_IDS, trimmed.toString()).commit()
        return true
      }
    }

    fun enqueueEvent(context: Context, eventObj: JSONObject) {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_EVENTS, "[]") ?: "[]"
        val arr = try {
          JSONArray(raw)
        } catch (_: Exception) {
          JSONArray()
        }
        arr.put(eventObj)

        val trimmed = JSONArray()
        val start = (arr.length() - MAX_QUEUED).coerceAtLeast(0)
        for (i in start until arr.length()) {
          trimmed.put(arr.get(i))
        }
        prefs.edit().putString(KEY_EVENTS, trimmed.toString()).commit()
      }
    }

    fun drainEvents(context: Context): List<Map<String, Any>> {
      synchronized(lock) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString(KEY_EVENTS, "[]") ?: "[]"
        prefs.edit().remove(KEY_EVENTS).commit()

        val arr = try {
          JSONArray(raw)
        } catch (_: Exception) {
          return emptyList()
        }
        val list = ArrayList<Map<String, Any>>(arr.length())
        for (i in 0 until arr.length()) {
          val obj = arr.optJSONObject(i) ?: continue
          list.add(
            mapOf(
              "id" to obj.optString("id"),
              "packageName" to obj.optString("packageName"),
              "appTitle" to obj.optString("appTitle"),
              "rawText" to obj.optString("rawText"),
              "receivedAtMs" to obj.optLong("receivedAtMs"),
            ),
          )
        }
        return list
      }
    }
  }
}
