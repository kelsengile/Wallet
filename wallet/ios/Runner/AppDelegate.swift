import Flutter
import UIKit
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var channel: FlutterMethodChannel?
  private var pending: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    channel = FlutterMethodChannel(
      name: "wallet/widget",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel?.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "takeAction":
        result(self?.pending)
        self?.pending = nil
      case "colors":
        let store = UserDefaults(suiteName: "group.com.example.Wallet")
        if let colors = call.arguments as? [String: NSNumber] {
          for (key, value) in colors { store?.set(value.intValue, forKey: key) }
        }
        WidgetCenter.shared.reloadAllTimelines()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Handles wallet://add/<type> from the widget.
  func openWidgetURL(_ url: URL) {
    guard url.scheme == "wallet", url.host == "add" else { return }
    pending = url.lastPathComponent
    channel?.invokeMethod("open", arguments: nil)
  }
}