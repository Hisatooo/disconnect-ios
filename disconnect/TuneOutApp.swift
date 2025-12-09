import SwiftUI
import FirebaseCore

// MARK: - Main App Structure
@main
struct TuneOutApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    // NavigationManagerの状態管理
    @StateObject private var navManager = NavigationManager.shared
    
    // ★追加 1: ここで UIStateModel を初期化します
    // これによりアプリが起動している間ずっとこのインスタンスが保持されます
    @StateObject private var uiState = UIStateModel()
    
    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $navManager.path) {
                
                ContentView()
                    .navigationDestination(for: AppDestination.self) { destination in
                        switch destination {
                        case .chat(let chatId):
                            // 実際のChatViewの実装に合わせて修正してください
                            // 例: ChatView(chatId: chatId)
                             Text("チャット画面 (ID: \(chatId))")
                            
                        case .profile(let userId):
                             Text("プロフィール画面 (ID: \(userId))")
                            
                        case .notificationList:
                            NotificationView()
                        }
                    }
            }
            // 環境オブジェクトとして navManager を注入
            .environmentObject(navManager)
            
            // ★追加 2: ここで uiState を注入します
            // これにより、NavigationStack内のすべての画面（ContentView, ChatViewなど）で
            // @EnvironmentObject として uiState を安全に参照できるようになります
            .environmentObject(uiState)
        }
    }
}
