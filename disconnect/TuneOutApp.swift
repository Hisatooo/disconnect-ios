import SwiftUI
import FirebaseCore
import FirebaseFirestore // データの取得に必要なので追加

// MARK: - Main App Structure
@main
struct TuneOutApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    // NavigationManagerの状態管理
    @StateObject private var navManager = NavigationManager.shared
    
    // UIStateModelの初期化
    @StateObject private var uiState = UIStateModel()
    
    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $navManager.path) {
                
                ContentView()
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

// MARK: - Helper Loaders
// ナビゲーションや通知からIDだけ渡された時に、Firestoreからデータを取得して画面を表示するための補助View

/// IDからChat情報を取得してChatViewを表示する
struct ChatLoaderView: View {
    let chatId: String
    @State private var chat: Chat?
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if let chat = chat {
                ChatView(chat: chat)
            } else if isLoading {
                ProgressView("Loading Chat...")
                    .navigationBarTitleDisplayMode(.inline)
            } else {
                Text("Chat not found")
                    .foregroundColor(.gray)
            }
        }
        .onAppear {
            fetchChat()
        }
    }
    
    private func fetchChat() {
        Firestore.firestore().collection("chatroom").document(chatId).getDocument { snapshot, error in
            isLoading = false
            if let document = snapshot, document.exists {
                do {
                    self.chat = try document.data(as: Chat.self)
                } catch {
                    print("Error decoding chat: \(error)")
                }
            } else {
                print("Error fetching chat: \(error?.localizedDescription ?? "Unknown error")")
            }
        }
    }
}

/// IDからUserProfileを取得してFriendsProfileViewを表示する
struct ProfileLoaderView: View {
    let userId: String
    @State private var user: UserProfile?
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if let user = user {
                FriendsProfileView(user: user)
            } else if isLoading {
                ProgressView("Loading Profile...")
                    .navigationBarTitleDisplayMode(.inline)
            } else {
                Text("User not found")
                    .foregroundColor(.gray)
            }
        }
        .onAppear {
            fetchUserProfile()
        }
    }
    
    private func fetchUserProfile() {
        Firestore.firestore().collection("users").document(userId).getDocument { snapshot, error in
            isLoading = false
            if let document = snapshot, document.exists {
                do {
                    self.user = try document.data(as: UserProfile.self)
                } catch {
                    print("Error decoding user: \(error)")
                }
            } else {
                print("Error fetching user: \(error?.localizedDescription ?? "Unknown error")")
            }
        }
    }
}
