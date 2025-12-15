import SwiftUI
import FirebaseFirestore

// MARK: - 友達のプロフィール画面
struct FriendsProfileView: View {
    let user: UserProfile
    
    @StateObject private var viewModel = FriendsProfileViewModel()
    @EnvironmentObject private var uiState: UIStateModel
    
    // ▼▼▼ 追加: キャンセル確認アラート用フラグ ▼▼▼
    @State private var showCancelAlert = false
    // ▲▲▲▲▲▲
    
    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                
                // MARK: - ヘッダー (アイコンと名前)
                VStack(spacing: 15) {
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
                
                // MARK: - Bio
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
                
                // MARK: - ユーザー情報 (統計)
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                    InfoCard(icon: "hourglass", title: "Age", value: user.age != nil ? "\(user.age!)" : "-")
                    
                    if let lastTune = user.last_tunetime {
                        InfoCard(icon: "clock.arrow.circlepath", title: "Last Session", value: formatTimeStringToDuration(lastTune))
                    }
                    if let longest = user.longest {
                        InfoCard(icon: "trophy.fill", title: "Best Record", value: formatMinutesToDuration(longest))
                    }
                    if let sumAll = user.sum_all {
                        InfoCard(icon: "chart.bar.fill", title: "Total Focus", value: formatMinutesToDuration(sumAll))
                    }
                    if let lastUpdated = user.lastUpdated {
                        InfoCard(icon: "arrow.triangle.2.circlepath", title: "Updated", value: formatDate(lastUpdated))
                    }
                }
                .padding(.horizontal)
                
                // MARK: - アクションボタン
                VStack(spacing: 16) {
                    
                    // フレンド申請ボタン
                    Button {
                        if viewModel.friendStatus == .requestSent {
                            // ▼▼▼ 修正: 即キャンセルではなくアラートを表示 ▼▼▼
                            showCancelAlert = true
                        } else {
                            viewModel.addFriendRequest()
                        }
                    } label: {
                        switch viewModel.friendStatus {
                        case .unknown, .sendingRequest:
                            ProgressView().tint(.white)
                        case .isFriend:
                            Label("Friends", systemImage: "checkmark")
                        case .notFriend:
                            Label("Add Friend", systemImage: "person.badge.plus")
                        case .requestSent:
                            // ▼▼▼ 修正: 申請中の表示 ▼▼▼
                            Label("Requesting Friend...", systemImage: "paperplane.fill")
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
                    
                    
                    // メッセージボタン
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
        
        .navigationDestination(item: $viewModel.navigateToChat) { chat in
            ChatView(chat: chat)
                .environmentObject(uiState)
        }
        .onAppear {
            viewModel.setTargetUserAndCheckStatus(user: user)
        }
        // ▼▼▼ 追加: キャンセル確認アラート ▼▼▼
        .alert("申請をキャンセルしますか？", isPresented: $showCancelAlert) {
            Button("いいえ", role: .cancel) { }
            Button("はい", role: .destructive) {
                viewModel.cancelFriendRequest()
            }
        } message: {
            Text("相手への友達申請を取り消します。")
        }
    }
    
    // MARK: - Helper Methods
    private func formatMinutesToDuration(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }
    
    private func formatTimeStringToDuration(_ timeString: String) -> String {
        guard timeString.count == 4, let timeInt = Int(timeString) else { return "-" }
        let h = timeInt / 100
        let m = timeInt % 100
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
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
        case .requestSent:
            // ▼▼▼ 修正: 申請中は待機中らしくグレー（または薄い色）にする ▼▼▼
            return Color.gray.opacity(0.6)
        case .notFriend, .error: return Color.blue
        case .unknown, .sendingRequest: return Color.blue.opacity(0.5)
        }
    }
    
    private func buttonIsEnabled() -> Bool {
        switch viewModel.friendStatus {
        case .notFriend, .error, .requestSent: return true
        default: return false
        }
    }
}
