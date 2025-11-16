import SwiftUI
import FirebaseFirestore // 'Timestamp' を使うために必要

// MARK: - UIデザイン (2) のカラー定義
extension Color {
    static let appBack = Color.black
    static let textColor = Color(hex: "E2E2E2")
    static let cardBackground = Color(hex: "1C1C1E")
    static let cardBorder = Color.white.opacity(0.08)
    static let onlineGreen = Color(hex: "22c55e") // Tailwind green-500
    static let statusGreen = Color(hex: "4ade80") // Tailwind green-400
    static let subtleGray = Color(hex: "6b7280") // Tailwind gray-500
}

// 16進数カラーコードをSwiftUIのColorに変換するためのヘルパー
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}


// MARK: - Friendsページのメインビュー
struct FriendsView: View {
    
    // (1) のロジック (ViewModel) を使用
    @StateObject private var viewModel = FriendsViewModel()
    
    // (2) のUI要素 (検索バー)
    @State private var searchText = ""

    // ★ 修正点 1: このViewも親から UIStateModel を受け取る
    @EnvironmentObject private var uiState: UIStateModel

    var body: some View {
        // (2) のUI (ZStack / 背景色)
        ZStack {
            Color.appBack.edgesIgnoringSafeArea(.all)
            
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        // 1. ヘッダー ( (2) のUI )
                        Text("Friends")
                            .font(.system(size: 36, weight: .black))
                            .foregroundColor(.white)
                            .padding(.horizontal)
                            .padding(.bottom, 24)

                        // 2. 友人リスト ( (1) のロジック + (2) のUI )
                        VStack(spacing: 12) {
                            
                            // (1) のロジック: activeUsers を (2) のUIで表示
                            if !viewModel.activeUsers.isEmpty {
                                // セクションタイトル ( (2) には無かったが (1) に合わせて追加)
                                Text("Tuning Out")
                                    .font(.title3.weight(.bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal)
                                    .padding(.bottom, 4)
                                
                                ForEach(viewModel.activeUsers, id: \.email) { user in
                                    // ★ 修正点 2: 遷移先に .environmentObject(uiState) を追加
                                    NavigationLink(destination:
                                        FriendsProfileView(user: user)
                                            .environmentObject(uiState)
                                    ) {
                                        FriendRowView(user: user, isOnline: true)
                                    }
                                    .buttonStyle(.plain) // NavigationLinkのスタイルを無効化
                                }
                            }
                            
                            // (1) のロジック: inactiveUsers を (2) のUIで表示
                            if !viewModel.inactiveUsers.isEmpty {
                                // セクションタイトル ( (2) には無かったが (1) に合わせて追加)
                                Text("Offline")
                                    .font(.title3.weight(.bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal)
                                    .padding(.top, 20) // Activeと間隔をあける
                                    .padding(.bottom, 4)
                                
                                ForEach(viewModel.inactiveUsers, id: \.email) { user in
                                    // ★ 修正点 3: 遷移先に .environmentObject(uiState) を追加
                                    NavigationLink(destination:
                                        FriendsProfileView(user: user)
                                            .environmentObject(uiState)
                                    ) {
                                        FriendRowView(user: user, isOnline: false)
                                    }
                                    .buttonStyle(.plain) // NavigationLinkのスタイルを無効化
                                }
                            }
                            
                            // (1) のロジック: 両方空の場合の表示 ( (2) のUI参考 )
                            if viewModel.activeUsers.isEmpty && viewModel.inactiveUsers.isEmpty {
                                Text("No friends are currently (DIS)CONNECTing.")
                                    .foregroundColor(.subtleGray)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.top, 20)
                            }
                        }
                        .padding(.horizontal)
                        
                        // 3. Find Communities ( (2) のUI )
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Find Communities")
                                .font(.title2.weight(.bold))
                                .foregroundColor(.white)
                            
                            // 検索バー
                            HStack(spacing: 0) {
                                Image(systemName: "magnifyingglass")
                                    .foregroundColor(.subtleGray)
                                    .padding(.leading, 16)
                                
                                TextField("Search for communities...", text: $searchText)
                                    .padding(.vertical, 16)
                                    .padding(.horizontal, 12)
                                    .foregroundColor(.white)
                                    .tint(.white) // キャレットの色
                            }
                            .background(Color.cardBackground)
                            .cornerRadius(.infinity)
                        }
                        .padding(.horizontal)
                        .padding(.top, 32)

                    }
                    .padding(.top, 24)
                }
                .navigationBarHidden(true) // カスタムヘッダーを使うため非表示
            }
        }
        .preferredColorScheme(.dark)
        // (1) のロジック (データ取得)
        .onAppear {
            viewModel.fetchFollowedUsers()
        }
        .dismissKeyboardOnTap()
    }
}

// MARK: - 友人リストの各行 ( (2) のUI + (1) のタイマーロジック )
struct FriendRowView: View {
    let user: UserProfile
    let isOnline: Bool
    
    // (1) の ActiveFriendCardView からタイマーロジックを移植
    @State private var remainingTimeText: String = ""
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        HStack(spacing: 16) {
            // (2) の AvatarView を (1) のロジック (UserProfile) で使用
            AvatarView(user: user, isOnline: isOnline)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(user.display_name)
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                
                // (1) のロジック: オンラインの時だけ "Tuning Out" を表示
                if isOnline {
                    Text("Tuning Out")
                        .font(.subheadline)
                        .foregroundColor(.statusGreen)
                } else {
                    // (2) のUIには無かったが、オフライン時の表示を追加
                    Text("Offline")
                        .font(.subheadline)
                        .foregroundColor(.subtleGray)
                }
            }
            
            Spacer()
            
            // (1) のロジック: オンラインの時だけタイマーを表示
            if isOnline {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(remainingTimeText) // (1) のタイマーロジック
                        .font(.system(size: 18, weight: .semibold))
                        .monospacedDigit()
                        .foregroundColor(.white)
                    Text("left")
                        .font(.subheadline)
                        .foregroundColor(.subtleGray)
                }
            }
        }
        .padding(16)
        .background(Color.cardBackground)
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.cardBorder, lineWidth: 1)
        )
        // (1) のタイマーロジック
        .onReceive(timer) { _ in
            if isOnline { updateRemainingTime() }
        }
        .onAppear {
            if isOnline { updateRemainingTime() }
        }
    }
    
    // (1) の ActiveFriendCardView から移植した関数
    private func updateRemainingTime() {
        // user.TuneTime (終了時刻) が存在するか確認
        guard let endTime = user.TuneTime?.dateValue() else {
            remainingTimeText = "--:--:--" // データがない場合
            return
        }
        
        // 現在時刻から終了時刻までの残り秒数を計算
        let remainingSeconds = endTime.timeIntervalSince(Date())
        
        if remainingSeconds > 0 {
            // 残り秒数を 時:分:秒 に変換
            let hours = Int(remainingSeconds) / 3600
            let minutes = (Int(remainingSeconds) % 3600) / 60
            let seconds = Int(remainingSeconds) % 60
            
            // "01:25:10" のようにフォーマット
            remainingTimeText = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            // 時間切れ
            remainingTimeText = "00:00:00"
        }
    }
}

// MARK: - アバターとオンラインインジケータ ( (2) のUI + (1) のロジック )
struct AvatarView: View {
    let user: UserProfile
    let isOnline: Bool
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            
            // (1) のロジック: AsyncImage で user.icon_url を使用
            AsyncImage(url: URL(string: user.icon_url)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    // (2) のプレースホルダーテキストの代わりに、(1) のデフォルトアイコンを使用
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.gray)
                }
            }
            .frame(width: 48, height: 48)
            .background(Color.subtleGray.opacity(0.3)) // (2) の bgColor の代わり
            .clipShape(Circle())

            // (1) のロジック: オンラインインジケータ
            if isOnline {
                Circle()
                    .fill(Color.onlineGreen)
                    .frame(width: 14, height: 14)
                    .overlay(
                        Circle().stroke(Color.cardBackground, lineWidth: 2)
                    )
            }
        }
    }
}

// MARK: - SwiftUIプレビュー
struct FriendsView_Previews: PreviewProvider {
    static var previews: some View {
        // ★ 修正点 4: プレビューにも .environmentObject を追加
        FriendsView()
            .environmentObject(UIStateModel())
    }
}
