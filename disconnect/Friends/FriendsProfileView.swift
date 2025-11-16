import SwiftUI
import FirebaseFirestore

// MARK: - 友達のプロフィール画面
struct FriendsProfileView: View {
    // 表示対象のユーザー情報を保持します
    let user: UserProfile
    
    // ◀︎◀︎ 1. ViewModel をインスタンス化
    // このView専用のロジック（フレンド申請、チャット作成）を担当
    @StateObject private var viewModel = FriendsProfileViewModel()
    
    // --- このViewも EnvironmentObject として uiState を受け取る ---
    @EnvironmentObject private var uiState: UIStateModel
    
    
    var body: some View {
        // コンテンツが画面に収まらない場合でもスクロールできるようにします
        ScrollView {
            VStack(spacing: 24) { // 各セクション間の余白を調整
                
                // MARK: - ヘッダー (アイコンと名前)
                VStack(spacing: 8) {
                    AsyncImage(url: URL(string: user.icon_url)) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        default:
                            Image(systemName: "person.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .foregroundStyle(Color.subtleGray)
                        }
                    }
                    .frame(width: 120, height: 120)
                    .background(Color.subtleGray.opacity(0.3))
                    .clipShape(Circle())
                    
                    Text(user.display_name)
                        .font(.title.bold())
                    
                    Text(user.email)
                        .font(.callout)
                        .foregroundStyle(Color.subtleGray)
                }
                
                // MARK: - Bio (自己紹介文)
                if let bio = user.bio, !bio.isEmpty {
                    Text(bio)
                        .font(.body)
                        .multilineTextAlignment(.center) // 中央揃え
                        .padding(.horizontal)
                }
                
                // MARK: - ユーザー情報 (統計)
                VStack(spacing: 16) {
                    Text("Statistics")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    HStack(spacing: 0) {
                        // user.sum_week を表示
                        StatView(value: user.sum_week, title: "Weekly Total")
                        Spacer()
                        // user.longest を表示
                        StatView(value: user.longest, title: "Longest Session")
                        Spacer()
                        // user.sum_all を表示
                        StatView(value: user.sum_all, title: "All Time")
                    }
                    .padding(20)
                    .background(Color.cardBackground)
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.cardBorder, lineWidth: 1)
                    )
                }
                
                // MARK: - アクションボタン
                HStack(spacing: 16) {
                    
                    // ◀︎◀︎ 2. フレンド申請ボタン (★ 修正 ★)
                    Button {
                        // ViewModel の関数を呼び出す (引数不要)
                        viewModel.addFriendRequest()
                    } label: {
                        // ViewModel の状態に応じてUIを変更
                        switch viewModel.friendStatus {
                        case .unknown, .sendingRequest:
                            ProgressView().tint(.white) // 処理中インジケータ
                        case .isFriend:
                            Text("Friends")
                        case .notFriend:
                            Text("Add Friend")
                        case .requestSent:
                            Text("Request Sent")
                        case .error:
                            Text("Error - Retry")
                        }
                    }
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 30) // 高さを確保
                    .padding()
                    // 状態に応じて背景色を変更
                    .background(buttonBackgroundColor())
                    .cornerRadius(16)
                    // 状態に応じてボタンを無効化
                    .disabled(!buttonIsEnabled())
                    
                    
                    // ◀︎◀︎ 3. メッセージボタン
                    Button {
                        // ViewModel の関数を呼び出す (引数不要)
                        viewModel.findOrCreateChatroom()
                    } label: {
                        Text("Message")
                            .font(.headline.weight(.bold))
                            .foregroundColor(Color.textColor)
                            .frame(maxWidth: .infinity, minHeight: 30) // 高さを確保
                            .padding()
                            .background(Color.cardBackground)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.cardBorder, lineWidth: 1)
                            )
                    }
                    // ◀︎◀︎ ★ 修正 ★
                    // 相手が「友達」でない場合はメッセージボタンを非表示 (または無効化)
                    // .isFriend 状態の時のみ表示する
                    .opacity(viewModel.friendStatus == .isFriend ? 1.0 : 0.5)
                    .disabled(viewModel.friendStatus != .isFriend)
                }

                Spacer()
            }
            .padding()
        }
        .background(Color.appBack.edgesIgnoringSafeArea(.all))
        .foregroundColor(Color.textColor)
        .navigationTitle(user.display_name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        
        // ◀︎◀︎ 4. 画面遷移のトリガー
        // viewModel.navigateToChat が (nilでない) Chat オブジェクトに変更されたら遷移する
        .navigationDestination(item: $viewModel.navigateToChat) { chat in
            // ChatView に取得（または作成）した chat オブジェクトを渡す
            ChatView(chat: chat)
                // --- uiState を ChatView に渡す ---
                .environmentObject(uiState)
        }
        // ◀︎◀︎ 5. ★ 追加 ★
        // 画面が表示されたら、ViewModelに対象ユーザーをセットし、ステータス確認を開始
        .onAppear {
            viewModel.setTargetUserAndCheckStatus(user: user)
        }
    }
    
    // MARK: - 補助関数 (ButtonのUI制御)
    
    /// 友達ステータスに応じてボタンの背景色を返す
    private func buttonBackgroundColor() -> Color {
        switch viewModel.friendStatus {
        case .isFriend:
            return Color.green // 既に友達
        case .requestSent:
            return Color.gray // 申請済み
        case .notFriend, .error:
            return Color.blue // 申請可能
        case .unknown, .sendingRequest:
            return Color.blue.opacity(0.5) // 処理中
        }
    }
    
    /// 友達ステータスに応じてボタンを有効/無効にする
    private func buttonIsEnabled() -> Bool {
        switch viewModel.friendStatus {
        case .notFriend, .error:
            return true // 申請可能 (またはエラーリトライ)
        case .unknown, .sendingRequest, .isFriend, .requestSent:
            return false // 申請中、既に友達、申請済み は押せない
        }
    }
}


// MARK: - 統計情報を表示するための補助ビュー (TimeInterval? 対応)
struct StatView: View {
    let value: TimeInterval?
    let title: String
    
    
    var body: some View {
        VStack(spacing: 4) {
            Text(timeFormatted(value ?? 0)) // ◀︎ nil の場合は "00:00:00" を表示
                .font(.title2.bold().monospacedDigit())
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.subtleGray)
        }
    }
    
    /// TimeInterval (秒) を HH:MM:SS 形式の文字列に変換する
    private func timeFormatted(_ totalSeconds: TimeInterval) -> String {
        let seconds = Int(totalSeconds)
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let remainingSeconds = seconds % 60
        
        // 常に HH:MM:SS 形式で表示
        return String(format: "%02d:%02d:%02d", hours, minutes, remainingSeconds)
    }
}



#Preview {
    // プレビュー用のダミーデータ
    let sampleUser = UserProfile(
        display_name: "田中 健太 (プレビュー)",
        created_at: Timestamp(date: Date()), // 必須
        email: "kenta.tanaka@example.com",   // 必須
        icon_url: "",                        // 必須
        age: 25,                             // 必須
        country: "Japan",                    // 必須
        
        // --- オプショナル・プロパティ ---
        startTime: nil,
        lastUpdated: nil,
        TuneTime: nil,
        longest: 3661,       // 1時間1分1秒
        sum_all: 100000,     // 約27時間
        sum_week: 12345,     // 約3時間
        fcmToken: nil,
        friends: nil,
        bio: "SwiftUIで開発中です。よろしくお願いします。" // bioを末尾に
    )

    NavigationStack {
        FriendsProfileView(user: sampleUser)
            .environment(\.colorScheme, .dark)
            // --- プレビューにも uiState を渡す ---
            .environmentObject(UIStateModel())
    }
}
