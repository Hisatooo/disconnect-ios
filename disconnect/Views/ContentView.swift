import SwiftUI

// MARK: - Main View with Tab Navigation
struct ContentView: View {
    // AuthViewModelのインスタンスを生成し、ログイン状態を監視
    @StateObject private var authViewModel = AuthViewModel()
    
    @State private var selectedTab: Tab = .tuneout
    
    // State to manage session activity across the app
    @State private var isSessionActive = false

    var body: some View {
        // --- ▼▼▼ 分岐ロジックを更新 ▼▼▼ ---
        
        // 1. ログイン状態をチェック
        if authViewModel.user != nil {
            // ログイン済みの場合
            
            // 2. プロフィール情報の有無をチェック
            if let profileExists = authViewModel.userProfileExists {
                if profileExists {
                    // プロフィールが存在する場合 -> メインのタブ画面へ
                    ZStack(alignment: .bottom) {
                        Group {
                            switch selectedTab {
                            case .home:
                                HomeView()
                            case .friends:
                                FriendsView()
                            case .tuneout:
                                TuneOutView(isSessionActive: $isSessionActive)
                            case .messages:
                                MessagesView()
                            case .profile:
                                ProfileView()
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if !isSessionActive {
                            CustomTabBar(selectedTab: $selectedTab, isSessionActive: $isSessionActive)
                                .transition(.move(edge: .bottom))
                        }
                    }
                    .animation(.easeInOut, value: isSessionActive)
                    .background(Color.black.edgesIgnoringSafeArea(.all))
                    .preferredColorScheme(.dark)
                    .environmentObject(authViewModel) // どのタブ画面からでもAuthViewModelにアクセスできるようにする

                } else {
                    // プロフィールが存在しない場合 -> プロフィール作成画面へ
                    CreateProfileView()
                        .environmentObject(authViewModel)
                }
            } else {
                // まだチェック中の場合 -> ローディング画面を表示
                ZStack {
                    Color.black.edgesIgnoringSafeArea(.all)
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("ユーザー情報を確認中...")
                        .foregroundColor(.white)
                        .padding(.top, 40)
                }
            }
            
        } else {
            // 未ログインの場合 -> ログイン画面へ
            LoginView()
                .environmentObject(authViewModel)
        }
        
        // --- ▲▲▲ ここまでが更新部分 ▲▲▲ ---
    }
}

// MARK: - SwiftUI Previews
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}

