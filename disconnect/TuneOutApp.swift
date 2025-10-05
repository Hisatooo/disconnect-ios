import SwiftUI
import FirebaseCore

// MARK: - Main App Structure
@main
struct TuneOutApp: App {
    // @UIApplicationDelegateAdaptor を使って、"Systems/AppDelegate.swift" ファイルで定義されている
    // AppDelegateクラスをSwiftUIのライフサイクルに接続します。
    // これにより、このファイル内に重複してAppDelegateを定義する必要がなくなります。
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
