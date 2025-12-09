// Views/ContentView.swift
import SwiftUI

// MARK: - 3. Main ContentView
struct ContentView: View {
    // AuthViewModelのインスタンスを生成し、ログイン状態を監視
    // (これはここで保持してOKです。App全体で共有する場合はApp.swiftに移動しますが、現状はここで管理)
    @StateObject private var authViewModel = AuthViewModel()
    
    // アプリ全体で共有するViewModel
    @StateObject private var timerViewModel = TimerViewModel()
    @StateObject private var screenTimeManager = ScreenTimeManager()
    
    // UIの状態管理
    // 【修正箇所】App.swiftから渡されるため、@StateObjectではなく@EnvironmentObjectに変更
    @EnvironmentObject var uiState: UIStateModel
    
    @State private var selectedTab: Tab = .tuneout
    
    var body: some View {
        // 1. ログイン状態をチェック
        if authViewModel.user != nil {
            // ログイン済みの場合
            
            // 2. プロフィール情報の有無をチェック
            if let profileExists = authViewModel.userProfileExists {
                if profileExists {
                    // プロフィールが存在する場合 -> メイン画面
                    
                    ZStack(alignment: .bottom) {
                        // ▼ メインコンテンツ
                        Group {
                            switch selectedTab {
                            case .home:
                                HomeView()
                                // EnvironmentObjectは自動で下位Viewに伝播するため、
                                // 明示的に .environmentObject(uiState) を渡す必要はありませんが、
                                // 念の為書いておいてもエラーにはなりません。
                                // (ただし、重複して書く必要はないため削除してもOKです)
                            case .friends:
                                FriendsView()
                            case .tuneout:
                                TuneOutView()
                            case .messages:
                                ChatListView()
                            case .profile:
                                ProfileView()
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        // タブバーが浮いているため、コンテンツを画面下端まで広げる
                        .ignoresSafeArea(edges: .bottom)
                        
                        // ▼▼▼ リキッドグラス・タブバー ▼▼▼
                        // 定義はItems.swiftにあるため、呼び出すだけでOK
                        if !uiState.isTabBarHidden {
                            LiquidGlassTabBar(
                                selectedTab: $selectedTab,
                                isSessionActive: timerViewModel.isTimerActive
                            )
                            .transition(.move(edge: .bottom).animation(.easeInOut(duration: 0.3)))
                            .zIndex(1) // コンテンツより手前に表示
                        }
                    }
                    .background(Color.black.edgesIgnoringSafeArea(.all))
                    .preferredColorScheme(.dark)
                    .environmentObject(authViewModel)
                    .environmentObject(timerViewModel)
                    .environmentObject(screenTimeManager)
                    // uiState は App.swift から流れてくるのでここでは不要ですが
                    // もし明示的に渡したい場合は書いても構いません（通常は不要）
                    
                } else {
                    // プロフィール未作成の場合 -> 作成画面
                    CreateProfileView()
                        .environmentObject(authViewModel)
                }
            } else {
                // プロフィール確認中 -> ローディング画面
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
            // 未ログインの場合 -> ログイン画面
            LoginView()
                .environmentObject(authViewModel)
        }
    }
}

// MARK: - Preview
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        // プレビュー用にモックデータを注入
        ContentView()
            .environmentObject(UIStateModel())
    }
}
