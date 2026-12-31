import Flutter
import UIKit
import UserNotifications

// UIScene lifecycle (Info.plist → UIApplicationSceneManifest →
// FlutterSceneDelegate). Apps built with the iOS 27 SDK must adopt it or
// they fail to launch, and it is what lets the app resize with the window —
// the iPhone Duo folding / unfolding, iPad Split View — instead of being
// letterboxed at a fixed iPhone size.
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Notification-center callbacks go through FlutterAppDelegate, which
    // fans them out to BOTH firebase_messaging and flutter_local_notifications.
    // Without this, firebase_messaging becomes the only delegate: foreground
    // (local) notifications never display and their taps never deep-link.
    // Stays HERE, not in the scene: the delegate must be set before launch
    // finishes or a cold-start notification tap is lost.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // With UIScene the engine is created by the scene, after launch — so
  // plugins register here instead of in didFinishLaunchingWithOptions.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
