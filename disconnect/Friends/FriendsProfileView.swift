import SwiftUI
import FirebaseFirestore

// MARK: - 友達のプロフィール画面
struct FriendsProfileView: View {
    // 表示対象のユーザー情報を保持します
    let user: UserProfile
    
    // このView専用のロジック（フレンド申請、チャット作成）を担当
    @StateObject private var viewModel = FriendsProfileViewModel()
    
    // uiState を受け取る
    @EnvironmentObject private var uiState: UIStateModel
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                
                // MARK: - ヘッダー (アイコンと名前)
                VStack(spacing: 15) {
                    // アイコン画像
                    ZStack(alignment: .bottomTrailing) {
                        AsyncImage(url: URL(string: user.icon_url)) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white, lineWidth: 3))
                                    .shadow(color: .cyan.opacity(0.4), radius: 10)
                            default:
                                Circle()
                                    .fill(LinearGradient(colors: [.blue.opacity(0.3), .purple.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 120, height: 120)
                                    .overlay(Image(systemName: "person.fill").font(.system(size: 40)).foregroundColor(.white))
                            }
                        }
                    }
                    
                    VStack(spacing: 5) {
                        Text(user.display_name)
                            .font(.title.bold())
                            .foregroundColor(.white)
                        
                        Text(user.email)
                            .font(.caption)
                            .foregroundStyle(Color.gray)
                    }
                }
                
                // MARK: - Bio (自己紹介文)
                if let bio = user.bio, !bio.isEmpty {
                    Text(bio)
                        .font(.body)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(12)
                        .padding(.horizontal)
                }
                
                // MARK: - ユーザー情報 (統計) - ProfileViewと同じ項目を表示
                // InfoCardはProfileView.swiftなどで定義済みのものを利用
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                    
                    // Age
                    InfoCard(icon: "hourglass", title: "Age", value: user.age != nil ? "\(user.age!)" : "-")
                    
                    // Last Session
                    if let lastTune = user.last_tunetime {
                        InfoCard(
                            icon: "clock.arrow.circlepath",
                            title: "Last Session",
                            value: formatTimeStringToDuration(lastTune)
                        )
                    }
                    
                    // Best Record
                    if let longest = user.longest {
                        InfoCard(
                            icon: "trophy.fill",
                            title: "Best Record",
                            value: formatMinutesToDuration(longest)
                        )
                    }
                    
                    // Total Focus
                    if let sumAll = user.sum_all {
                        InfoCard(
                            icon: "chart.bar.fill",
                            title: "Total Focus",
                            value: formatMinutesToDuration(sumAll)
                        )
                    }
                    
                    // Last Updated
                    if let lastUpdated = user.lastUpdated {
                        InfoCard(
                            icon: "arrow.triangle.2.circlepath",
                            title: "Updated",
                            value: formatDate(lastUpdated)
                        )
                    }
                }
                .padding(.horizontal)
                
                // MARK: - アクションボタン
                VStack(spacing: 16) {
                    
                    // フレンド申請ボタン
                    Button {
                        viewModel.addFriendRequest()
                    } label: {
                        switch viewModel.friendStatus {
                        case .unknown, .sendingRequest:
                            ProgressView().tint(.white)
                        case .isFriend:
                            Label("Friends", systemImage: "checkmark")
                        case .notFriend:
                            Label("Add Friend", systemImage: "person.badge.plus")
                        case .requestSent:
                            Label("Request Sent", systemImage: "clock")
                        case .error:
                            Label("Error - Retry", systemImage: "exclamationmark.triangle")
                        }
                    }
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(buttonBackgroundColor())
                    .cornerRadius(12)
                    .disabled(!buttonIsEnabled())
                    
                    
                    // メッセージボタン (友達の時のみ表示)
                    if viewModel.friendStatus == .isFriend {
                        Button {
                            viewModel.findOrCreateChatroom()
                        } label: {
                            Label("Message", systemImage: "bubble.left.and.bubble.right.fill")
                                .font(.headline.weight(.bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .background(Color.white.opacity(0.1))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                )
                        }
                    }
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .padding(.top)
        }
        .background(Color.black.edgesIgnoringSafeArea(.all))
        .foregroundColor(.white)
        .navigationTitle(user.display_name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        
        // 画面遷移
        .navigationDestination(item: $viewModel.navigateToChat) { chat in
            ChatView(chat: chat)
                .environmentObject(uiState)
        }
        // 初期化処理
        .onAppear {
            viewModel.setTargetUserAndCheckStatus(user: user)
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatMinutesToDuration(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 {
            return "\(h)h \(m)m"
        } else {
            return "\(m)m"
        }
    }
    
    private func formatTimeStringToDuration(_ timeString: String) -> String {
        guard timeString.count == 4, let timeInt = Int(timeString) else { return "-" }
        let h = timeInt / 100
        let m = timeInt % 100
        
        if h > 0 {
            return "\(h)h \(m)m"
        } else {
            return "\(m)m"
        }
    }
    
    private func formatDate(_ timestamp: Timestamp) -> String {
        let date = timestamp.dateValue()
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: date)
    }
    
    // MARK: - Button Logic
    
    private func buttonBackgroundColor() -> Color {
        switch viewModel.friendStatus {
        case .isFriend: return Color.green.opacity(0.8)
        case .requestSent: return Color.gray
        case .notFriend, .error: return Color.blue
        case .unknown, .sendingRequest: return Color.blue.opacity(0.5)
        }
    }
    
    private func buttonIsEnabled() -> Bool {
        switch viewModel.friendStatus {
        case .notFriend, .error: return true
        default: return false
        }
    }
}



#Preview {
    // プレビュー用のダミーデータ
    let sampleUser = UserProfile(
        display_name: "田中 健太 (プレビュー)",
        created_at: Timestamp(date: Date()),
        email: "kenta.tanaka@example.com",
        icon_url: "",
        age: 25,
        
        startTime: nil,
        lastUpdated: Timestamp(date: Date()),
        TuneTime: nil,
        last_tunetime: "0130", // 1h 30m
        longest: 90,           // 90分
        sum_all: 1000,         // 1000分
        sum_week: 120,         // 120分
        fcmToken: nil,
        friends: nil,
        bio: "SwiftUIで開発中です。よろしくお願いします。"
    )

    NavigationStack {
        FriendsProfileView(user: sampleUser)
            .environment(\.colorScheme, .dark)
            .environmentObject(UIStateModel())
    }
}
