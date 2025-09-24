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
                            switch selectedTab {
                            case .home:
                                HomeView()
                            case .friends:
                                FriendsView()
                            case .tuneout:
                                TuneOutView()
                            case .messages:
                                // --- ▼▼▼ 2. ChatListViewにuiStateを渡す ▼▼▼ ---
                                ChatListView()
                                    .environmentObject(uiState)
                            case .profile:
                                ProfileView()
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        // --- ▼▼▼ 3. isTabBarHiddenがfalseの場合のみタブバーを表示 ▼▼▼ ---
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
