import BackgroundTasks
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let recurringTaskId = "com.nishdev.movest.recurring_check"
  private static let callbackHandleKey = "moneymanager_recurring_callback_handle"
  private static let clockChannelName = "com.nishdev.movest/clock"
  private static let workerChannelName = "com.nishdev.movest/background_worker"
  private static let autoCaptureChannelName = "com.nishdev.movest/auto_capture"

  private var registeredMessengers = Set<ObjectIdentifier>()
  private var autoCaptureChannel: FlutterMethodChannel?
  private var pendingSharedText: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    if #available(iOS 13.0, *) {
      BGTaskScheduler.shared.register(
        forTaskWithIdentifier: Self.recurringTaskId,
        using: nil
      ) { [weak self] task in
        guard let refreshTask = task as? BGAppRefreshTask else {
          task.setTaskCompleted(success: false)
          return
        }
        self?.handleIosBackgroundRefresh(task: refreshTask)
      }
    }
    if let controller = window?.rootViewController as? FlutterViewController {
      registerPlatformChannels(messenger: controller.binaryMessenger)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if url.scheme?.lowercased() == "movest",
       url.host?.lowercased() == "capture",
       let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
       let text = components.queryItems?.first(where: { $0.name == "text" })?.value?
         .trimmingCharacters(in: .whitespacesAndNewlines),
       !text.isEmpty
    {
      pendingSharedText = text
      autoCaptureChannel?.invokeMethod("onSharedTextAvailable", arguments: nil)
      return true
    }
    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MoneymanagerPlatformChannels") {
      registerPlatformChannels(messenger: registrar.messenger())
    }
  }

  private func registerPlatformChannels(messenger: FlutterBinaryMessenger) {
    let id = ObjectIdentifier(messenger as AnyObject)
    if registeredMessengers.contains(id) { return }
    registeredMessengers.insert(id)

    let clockChannel = FlutterMethodChannel(
      name: Self.clockChannelName,
      binaryMessenger: messenger
    )
    clockChannel.setMethodCallHandler { call, result in
      if call.method == "getMonotonicClock" {
        let elapsedMs = Int64(ProcessInfo.processInfo.systemUptime * 1000.0)
        result([
          "elapsedMs": elapsedMs,
          "bootCount": 1,
        ])
      } else {
        result(FlutterMethodNotImplemented)
      }
    }

    let captureChannel = FlutterMethodChannel(
      name: Self.autoCaptureChannelName,
      binaryMessenger: messenger
    )
    autoCaptureChannel = captureChannel
    captureChannel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "isNotificationAccessEnabled":
        // iOS does not expose 3rd-party notification listeners; capture uses 1-tap Paste / Share.
        result(false)
      case "openNotificationAccessSettings":
        result(nil)
      case "drainPendingNotifications":
        result([])
      case "consumePendingSharedText":
        let text = self?.pendingSharedText
        self?.pendingSharedText = nil
        result(text)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let workerChannel = FlutterMethodChannel(
      name: Self.workerChannelName,
      binaryMessenger: messenger
    )
    workerChannel.setMethodCallHandler { [weak self] call, result in
      if call.method == "registerPeriodicRecurringCheck" {
        guard
          let args = call.arguments as? [String: Any],
          let handleNumber = args["callbackHandle"] as? NSNumber
        else {
          result(FlutterError(code: "invalid_args", message: "Missing callbackHandle", details: nil))
          return
        }
        let intervalHours = (args["intervalHours"] as? NSNumber)?.doubleValue ?? 6.0
        UserDefaults.standard.set(handleNumber.int64Value, forKey: Self.callbackHandleKey)
        self?.scheduleIosBackgroundRefresh(intervalHours: intervalHours)
        result(nil)
      } else if call.method == "markBackgroundTaskCompleted" {
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func scheduleIosBackgroundRefresh(intervalHours: Double) {
    guard #available(iOS 13.0, *) else { return }
    let request = BGAppRefreshTaskRequest(identifier: Self.recurringTaskId)
    let clampedHours = max(1.0, intervalHours)
    request.earliestBeginDate = Date(timeIntervalSinceNow: clampedHours * 3600.0)
    try? BGTaskScheduler.shared.submit(request)
  }

  @available(iOS 13.0, *)
  private func handleIosBackgroundRefresh(task: BGAppRefreshTask) {
    scheduleIosBackgroundRefresh(intervalHours: 6.0)

    let handle = UserDefaults.standard.object(forKey: Self.callbackHandleKey) as? Int64 ?? 0
    guard
      handle > 0,
      let callbackInfo = FlutterCallbackCache.lookupCallbackInformation(handle)
    else {
      task.setTaskCompleted(success: false)
      return
    }

    DispatchQueue.main.async {
      var engine: FlutterEngine? = FlutterEngine(
        name: "RecurringBackgroundEngine",
        project: nil,
        allowHeadlessExecution: true
      )
      var finished = false
      let complete: (Bool) -> Void = { success in
        if finished { return }
        finished = true
        task.setTaskCompleted(success: success)
        engine?.destroyContext()
        engine = nil
      }

      task.expirationHandler = {
        DispatchQueue.main.async { complete(false) }
      }

      guard let runningEngine = engine else {
        complete(false)
        return
      }

      let channel = FlutterMethodChannel(
        name: Self.workerChannelName,
        binaryMessenger: runningEngine.binaryMessenger
      )
      channel.setMethodCallHandler { call, result in
        if call.method == "markBackgroundTaskCompleted" {
          let ok = (call.arguments as? [String: Any])?["success"] as? Bool ?? true
          result(nil)
          complete(ok)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }

      runningEngine.run(
        withEntrypoint: callbackInfo.callbackName,
        libraryURI: callbackInfo.callbackLibraryPath
      )
      GeneratedPluginRegistrant.register(with: runningEngine)
    }
  }
}
