import Flutter
import UIKit
import WidgetKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PddStreakWidget") {
      PddStreakWidget.register(with: registrar)
    }
  }
}

final class PddStreakWidget: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "pdd/streak_widget", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(PddStreakWidget(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "update" else { result(FlutterMethodNotImplemented); return }
    guard let snapshot = call.arguments as? [String: Any],
          let directory = FileManager.default.containerURL(
              forSecurityApplicationGroupIdentifier: "group.online.pdddrive.israel.streak") else {
      result(FlutterError(code: "widget_storage_unavailable", message: "App Group is unavailable", details: nil))
      return
    }
    do {
      let url = directory.appendingPathComponent("streak.json")
      let data = try JSONSerialization.data(withJSONObject: snapshot, options: [.sortedKeys])
      if (try? Data(contentsOf: url)) != data {
        try data.write(to: url, options: .atomic)
        WidgetCenter.shared.reloadTimelines(ofKind: "PddStudyStreak")
      }
      result(nil)
    } catch {
      result(FlutterError(code: "widget_write_failed", message: "Could not update widget", details: nil))
    }
  }
}
