package com.example.moneymanager_mobile

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.concurrent.futures.CallbackToFutureAdapter
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ListenableWorker
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.FlutterCallbackInformation
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Lightweight, offline-capable periodic WorkManager worker compiled directly
 * inside `:app` using Built-in Kotlin (no KGP plugin dependency).
 */
class RecurringBackgroundWorker(
  applicationContext: Context,
  workerParams: WorkerParameters,
) : ListenableWorker(applicationContext, workerParams) {

  companion object {
    const val CHANNEL_NAME = "com.example.moneymanager_mobile/background_worker"
    private const val PREFS_NAME = "moneymanager_recurring_worker"
    private const val KEY_CALLBACK_HANDLE = "callback_handle"
    private const val UNIQUE_WORK_NAME = "com.example.moneymanager_mobile.recurring_check"
    private const val TIMEOUT_MS = 30_000L

    fun schedulePeriodic(
      context: Context,
      callbackHandle: Long,
      intervalHours: Long,
    ) {
      context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .edit()
        .putLong(KEY_CALLBACK_HANDLE, callbackHandle)
        .apply()

      val safeInterval = intervalHours.coerceAtLeast(1L)
      val constraints = Constraints.Builder()
        .setRequiredNetworkType(NetworkType.NOT_REQUIRED)
        .build()

      val request = PeriodicWorkRequest.Builder(
        RecurringBackgroundWorker::class.java,
        safeInterval,
        TimeUnit.HOURS,
      )
        .setInitialDelay(15, TimeUnit.MINUTES)
        .setConstraints(constraints)
        .build()

      WorkManager.getInstance(context).enqueueUniquePeriodicWork(
        UNIQUE_WORK_NAME,
        ExistingPeriodicWorkPolicy.UPDATE,
        request,
      )
    }

    private fun readCallbackHandle(context: Context): Long {
      return context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        .getLong(KEY_CALLBACK_HANDLE, -1L)
    }
  }

  private val mainHandler = Handler(Looper.getMainLooper())
  private val finished = AtomicBoolean(false)

  @Volatile
  private var engine: FlutterEngine? = null

  private var completer: CallbackToFutureAdapter.Completer<Result>? = null
  private val timeoutRunnable = Runnable {
    finishWorker(Result.retry())
  }

  override fun startWork(): ListenableFuture<Result> {
    return CallbackToFutureAdapter.getFuture { c ->
      completer = c

      val callbackHandle = readCallbackHandle(applicationContext)
      if (callbackHandle <= 0L) {
        c.set(Result.success())
        return@getFuture "no-callback-handle"
      }

      val loader = FlutterInjector.instance().flutterLoader()
      if (!loader.initialized()) {
        loader.startInitialization(applicationContext)
      }

      loader.ensureInitializationCompleteAsync(
        applicationContext,
        null,
        mainHandler,
      ) {
        if (finished.get() || isStopped) {
          finishWorker(Result.success())
          return@ensureInitializationCompleteAsync
        }

        val callbackInfo = FlutterCallbackInformation.lookupCallbackInformation(callbackHandle)
        if (callbackInfo == null) {
          finishWorker(Result.failure())
          return@ensureInitializationCompleteAsync
        }

        val bundlePath = loader.findAppBundlePath()
        val flutterEngine = FlutterEngine(applicationContext)
        engine = flutterEngine

        MethodChannel(
          flutterEngine.dartExecutor.binaryMessenger,
          CHANNEL_NAME,
        ).setMethodCallHandler { call, result ->
          if (call.method == "markBackgroundTaskCompleted") {
            val ok = call.argument<Boolean>("success") ?: true
            result.success(null)
            finishWorker(if (ok) Result.success() else Result.retry())
          } else {
            result.notImplemented()
          }
        }

        mainHandler.postDelayed(timeoutRunnable, TIMEOUT_MS)
        flutterEngine.dartExecutor.executeDartCallback(
          DartExecutor.DartCallback(
            applicationContext.assets,
            bundlePath,
            callbackInfo,
          ),
        )
      }

      "RecurringBackgroundWorker"
    }
  }

  override fun onStopped() {
    finishWorker(null)
  }

  private fun finishWorker(result: Result?) {
    if (!finished.compareAndSet(false, true)) return
    mainHandler.removeCallbacks(timeoutRunnable)

    if (result != null) {
      completer?.set(result)
    }

    val engineToDestroy = engine
    engine = null
    if (engineToDestroy != null) {
      mainHandler.post {
        engineToDestroy.destroy()
      }
    }
  }
}
