// ContentView.swift (修正版)
import SwiftUI

// MARK: - Main View with Tab Navigation
struct ContentView: View {
    // AuthViewModelのインスタンスを生成し、ログイン状態を監視
    @StateObject private var authViewModel = AuthViewModel()
    
    // アプリ全体で共有するViewModel
    @StateObject private var timerViewModel = TimerViewModel()
    @StateObject private var screenTimeManager = ScreenTimeManager()
    
    // --- ▼▼▼ 1. UIStateModelをここで生成し、所有する ▼▼▼ ---
    @StateObject private var uiState = UIStateModel()
    
    @State private var selectedTab: Tab = .tuneout
    
    var body: some View {
        // 1. ログイン状態をチェック
        if authViewModel.user != nil {
            // ログイン済みの場合
            
            // 2. プロフィール情報の有無をチェック
            if let profileExists = authViewModel.userProfileExists {
                if profileExists {
                    // プロフィールが存在する場合 -> メインのタブ画面へ
                    ZStack(alignment: .bottom) {
                        Group {
                            // --- ▼▼▼ ★ 修正点 1 ★ ▼▼▼ ---
                            // 各Viewに個別に environmentObject(uiState) を渡す
                            switch selectedTab {
                            case .home:
                                HomeView()
                                    .environmentObject(uiState)
                            case .friends:
                                FriendsView()
                                    .environmentObject(uiState) // ◀︎ これを追加
                            case .tuneout:
                                TuneOutView()
                                    .environmentObject(uiState)
                            case .messages:
                                ChatListView()
                                    .environmentObject(uiState) // ◀︎ これも個別に設定
                            case .profile:
                                ProfileView()
                                    .environmentObject(uiState)
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // --- ▼▼▼ 2. isTabBarHiddenがfalseの場合のみタブバーを表示 ▼▼▼ ---
                        if !uiState.isTabBarHidden {
                            CustomTabBar(selectedTab: $selectedTab, isSessionActive: $timerViewModel.isTimerActive)
                                .transition(.move(edge: .bottom).animation(.easeInOut(duration: 0.3)))
                        }
                    }
                    .background(Color.black.edgesIgnoringSafeArea(.all))
                    .preferredColorScheme(.dark)
                    .environmentObject(authViewModel)
                    .environmentObject(timerViewModel)
                    .environmentObject(screenTimeManager)
                    // --- ▼▼▼ ★ 修正点 2 ★ ▼▼▼ ---
                    // グローバルな .environmentObject(uiState) は削除 (個別に渡すため)
                    // .environmentObject(uiState) // ◀︎ この行を削除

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
    }
}

// (ContentView_Previews と Tab enumの定義は変更なしと仮定)

struct ContentView_Previews: PreviewProvider {

    static var previews: some View {

        ContentView()

    }

}
