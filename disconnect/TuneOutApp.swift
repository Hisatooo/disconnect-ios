import SwiftUI
import FirebaseCore

// MARK: - Firebase Setup (AppDelegate)
// Firebaseを初期化するためのAppDelegateクラス
class AppDelegate: NSObject, UIApplicationDelegate {
  func application(_ application: UIApplication,
                   didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil) -> Bool {
      
    // アプリケーションの起動時にFirebaseを構成（初期化）する
    FirebaseApp.configure()
    print("✅ Firebase configured successfully.")

    return true
  }
}

// MARK: - Main App Structure
@main
struct TuneOutApp: App {
    // @UIApplicationDelegateAdaptor を使って、上で定義したAppDelegateをSwiftUIのライフサイクルに接続する
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
