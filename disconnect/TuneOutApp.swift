import SwiftUI
import FirebaseCore

// MARK: - Main App Structure
@main
struct TuneOutApp: App {
    // @UIApplicationDelegateAdaptor を使って、"Systems/AppDelegate.swift" ファイルで定義されている
    // AppDelegateクラスをSwiftUIのライフサイクルに接続します。
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    // ★追加: NavigationManagerの状態を監視するためのStateObject
    // これにより、AppDelegateからの指示で画面遷移が発生した際にViewが反応できます
    @StateObject private var navManager = NavigationManager.shared
    
    var body: some Scene {
        WindowGroup {
            // ★変更: NavigationStackで全体を包み、パスをバインドします
            NavigationStack(path: $navManager.path) {
                
                ContentView()
                    // ▼▼▼ ここで画面遷移先を定義します ▼▼▼
                    // AppDestinationのケースに応じて、表示するViewを切り替えます
                    .navigationDestination(for: AppDestination.self) { destination in
                        switch destination {
                        case .chat(let chatId):
                            // メッセージ通知などから遷移
                            // ※実際には ChatView(chatId: chatId) のように実装してください
                            Text("チャット画面 (ID: \(chatId))")
                            
                        case .profile(let userId):
                            // ユーザープロフィールへ遷移
                            // ※実際には ProfileView(userId: userId) のように実装してください
                            Text("プロフィール画面 (ID: \(userId))")
                            
                        case .notificationList:
                            // 通知一覧画面へ遷移
                            NotificationView()
                        }
                    }
            }
            // 子Viewからも navManager にアクセスできるようにしておくと便利です
            .environmentObject(navManager)
        }
    }
}
