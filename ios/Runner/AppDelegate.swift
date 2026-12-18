import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Local notices (flutter_local_notifications): shown in the foreground, taps reach Dart.
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "RingBridge") {
      RingBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PrivacyCover") {
      PrivacyCover.register(with: registrar)
    }
  }
}

/// Keeps the screen out of the app switcher while Dart asks for it
/// (lib/privacy_cover.dart, channel jp.voltgen/privacy, setSecure{on}).
///
/// While on, a plain view covers every window from the moment the app
/// stops being active until it is active again. The app uses scenes, so
/// the app delegate is not told about these moments; the notifications
/// are posted either way.
final class PrivacyCover: NSObject {
  private var on = false
  private var covers: [UIView] = []

  static func register(with registrar: FlutterPluginRegistrar) {
    let cover = PrivacyCover()
    FlutterMethodChannel(name: "jp.voltgen/privacy", binaryMessenger: registrar.messenger())
      .setMethodCallHandler(cover.handle)
    let center = NotificationCenter.default
    center.addObserver(cover, selector: #selector(PrivacyCover.willResignActive),
                       name: UIApplication.willResignActiveNotification, object: nil)
    center.addObserver(cover, selector: #selector(PrivacyCover.didBecomeActive),
                       name: UIApplication.didBecomeActiveNotification, object: nil)
    // Keeps the cover alive with the registrar.
    registrar.publish(cover)
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "setSecure" else {
      result(FlutterMethodNotImplemented)
      return
    }
    on = (call.arguments as? [String: Any])?["on"] as? Bool ?? false
    if !on {
      uncover()
    } else if UIApplication.shared.applicationState != .active {
      cover()
    }
    result(nil)
  }

  @objc private func willResignActive() {
    if on { cover() }
  }

  @objc private func didBecomeActive() {
    uncover()
  }

  private func cover() {
    guard covers.isEmpty else { return }
    for scene in UIApplication.shared.connectedScenes {
      guard let scene = scene as? UIWindowScene else { continue }
      for window in scene.windows {
        let view = UIView(frame: window.bounds)
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.backgroundColor = .systemBackground
        window.addSubview(view)
        covers.append(view)
      }
    }
  }

  private func uncover() {
    covers.forEach { $0.removeFromSuperview() }
    covers.removeAll()
  }
}
