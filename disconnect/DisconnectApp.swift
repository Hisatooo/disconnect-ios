import SwiftUI
import FirebaseCore
import FirebaseFirestore // データの取得に必要なので追加

// MARK: - Main App Structure
@main
struct DisconnectApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    // NavigationManagerの状態管理
    @StateObject private var navManager = NavigationManager.shared
    
    // UIStateModelの初期化
    @StateObject private var uiState = UIStateModel()
    
    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $navManager.path) {
                
                IsLoginView()
                    .navigationDestination(for: AppDestination.self) { destination in
                        switch destination {
                        case .chat(let chatId):
                            // IDを使ってデータを取得し、ChatViewを表示するローダーを呼ぶ
                            ChatLoaderView(chatId: chatId)
                                .environmentObject(uiState)
                            
                        case .profile(let userId):
                            // IDを使ってデータを取得し、FriendsProfileViewを表示するローダーを呼ぶ
                            ProfileLoaderView(userId: userId)
                                .environmentObject(uiState)
                            
                        case .notificationList:
                            NotificationView()
                        }
                    }
            }
            // 環境オブジェクトとして navManager を注入
            .environmentObject(navManager)
            
            // 環境オブジェクトとして uiState を注入
            .environmentObject(uiState)
        }
    }
}
