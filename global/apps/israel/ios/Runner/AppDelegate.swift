import Flutter
import UIKit
import WidgetKit
import UserNotifications
import AuthenticationServices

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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IsraelAppleSignIn") {
      IsraelAppleSignIn.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PddStreakWidget") {
      PddStreakWidget.register(with: registrar)
    }
  }
}

// Keep the controller and the window of this Flutter scene until the system
// finishes. A request started while the app is inactive cannot present a sheet.
final class IsraelAppleSignIn: NSObject, FlutterPlugin, ASAuthorizationControllerDelegate {
  private final class Presentation: NSObject, ASAuthorizationControllerPresentationContextProviding {
    let window: UIWindow
    init(_ window: UIWindow) { self.window = window }
    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
      window
    }
  }
  private let registrar: FlutterPluginRegistrar
  private var controller: ASAuthorizationController?
  private var result: FlutterResult?
  private var presentation: Presentation?

  init(registrar: FlutterPluginRegistrar) { self.registrar = registrar }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "il/apple_sign_in", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(IsraelAppleSignIn(registrar: registrar), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "signIn" else { result(FlutterMethodNotImplemented); return }
    guard self.result == nil else {
      result(FlutterError(code: "apple_busy", message: nil, details: nil))
      return
    }
    self.result = result
    present(remaining: 10)
  }

  private func present(remaining: Int) {
    guard let window = registrar.viewController?.viewIfLoaded?.window,
          window.windowScene?.activationState == .foregroundActive,
          window.isKeyWindow else {
      if remaining > 0 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
          self?.present(remaining: remaining - 1)
        }
      } else {
        finish(FlutterError(code: "apple_no_window", message: nil, details: nil))
      }
      return
    }
    presentation = Presentation(window)
    let request = ASAuthorizationAppleIDProvider().createRequest()
    request.requestedScopes = [.email, .fullName]
    let auth = ASAuthorizationController(authorizationRequests: [request])
    controller = auth
    auth.presentationContextProvider = presentation
    auth.delegate = self
    auth.performRequests()
    DispatchQueue.main.asyncAfter(deadline: .now() + 600) { [weak self, weak auth] in
      guard let self = self, let auth = auth, self.controller === auth else { return }
      self.finish(FlutterError(code: "canceled", message: nil, details: nil))
      if #available(iOS 16.0, *) { auth.cancel() }
    }
  }

  func authorizationController(controller: ASAuthorizationController,
                               didCompleteWithAuthorization authorization: ASAuthorization) {
    guard self.controller === controller else { return }
    guard let id = authorization.credential as? ASAuthorizationAppleIDCredential,
          let token = id.identityToken.flatMap({ String(data: $0, encoding: .utf8) }),
          !token.isEmpty, !id.user.isEmpty else {
      finish(FlutterError(code: "apple_invalidResponse", message: nil, details: nil))
      return
    }
    var fields = ["userIdentifier": id.user, "identityToken": token]
    fields["authorizationCode"] = id.authorizationCode.flatMap { String(data: $0, encoding: .utf8) }
    fields["givenName"] = id.fullName?.givenName
    fields["familyName"] = id.fullName?.familyName
    fields["email"] = id.email
    finish(fields)
  }

  func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
    guard self.controller === controller else { return }
    let ns = error as NSError
    let underlying = ns.userInfo[NSUnderlyingErrorKey] as? NSError
    let code: String
    if (error as? ASAuthorizationError)?.code == .canceled {
      code = "canceled"
    } else if ns.domain == NSURLErrorDomain || underlying?.domain == NSURLErrorDomain {
      code = "network_error"
    } else if let cause = underlying, ["AKAuthenticationError", "AKAuthenticationErrorDomain"].contains(cause.domain),
              (-99999...99999).contains(cause.code) {
      code = "apple_ak_\(cause.code)"
    } else if let auth = error as? ASAuthorizationError {
      switch auth.code {
      case .unknown: code = "apple_unknown"
      case .failed: code = "apple_failed"
      case .invalidResponse: code = "apple_invalidResponse"
      case .notHandled: code = "apple_notHandled"
      case .notInteractive: code = "apple_notInteractive"
      default: code = "apple_as_\(auth.code.rawValue)"
      }
    } else {
      code = "apple_unknown"
    }
    finish(FlutterError(code: code, message: nil, details: nil))
  }

  private func finish(_ value: Any) {
    let completion = result
    controller?.delegate = nil
    controller?.presentationContextProvider = nil
    controller = nil
    presentation = nil
    result = nil
    completion?(value)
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
