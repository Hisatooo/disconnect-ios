import SwiftUI
import FirebaseAuth
import FirebaseFirestore

// MARK: - UIデザイン (カラー定義)
extension Color {
    static let appBack = Color.black
    static let textColor = Color(hex: "E2E2E2")
    static let cardBackground = Color(hex: "1C1C1E")
    static let cardBorder = Color.white.opacity(0.08)
    static let onlineGreen = Color(hex: "22c55e")
    static let statusGreen = Color(hex: "4ade80")
    static let subtleGray = Color(hex: "6b7280")
}

// 16進数カラーコード変換ヘルパー
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
    }
}

// MARK: - Friendsページのメインビュー
struct FriendsView: View {
    @StateObject private var viewModel = FriendsViewModel()
    @EnvironmentObject private var uiState: UIStateModel

    // ▼▼▼ 検索機能用のState ▼▼▼
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var foundUser: UserProfile? = nil      // 見つかったユーザー
    @State private var navigateToSearchResult = false     // 遷移トリガー
    @State private var showErrorAlert = false             // エラーアラート表示
    @State private var errorMessage = ""                  // エラーメッセージ内容
    @State private var selectedTab = 0
    @State private var showCreateGroup = false
    @StateObject private var groupViewModel = GroupViewModel()
    // ▲▲▲▲▲▲

    var body: some View {
        ZStack {
            Color.appBack.edgesIgnoringSafeArea(.all)
            
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        
                        // ▼▼▼ 1. ヘッダー (通知ボタン付き) ▼▼▼
                        HStack {
                            Text("Friends")
                                .font(.system(size: 36, weight: .black))
                                .foregroundColor(.white)
                            
                            Spacer()
                            
                            // フレンドリクエスト画面への遷移ボタン
                            NavigationLink(destination: FriendsRequestView().navigationBarHidden(true)) {
                                ZStack {
                                    Circle()
                                        .fill(Color.cardBackground)
                                        .frame(width: 44, height: 44)
                                        .overlay(
                                            Circle().stroke(Color.cardBorder, lineWidth: 1)
                                        )
                                    
                                    Image(systemName: "bell.badge.fill") // 通知アイコン
                                        .font(.system(size: 20))
                                        .foregroundColor(.white)
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 24)
                        // ▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲▲

                        // タブ選択
                        HStack(spacing: 8) {
                            Button(action: { selectedTab = 0 }) {
                                Text("フレンド")
                                    .font(.subheadline).fontWeight(.bold)
                                    .foregroundColor(selectedTab == 0 ? .black : .white)
                                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(selectedTab == 0 ? Color.white : Color.white.opacity(0.08))
                                    .cornerRadius(20)
                            }
                            Button(action: { selectedTab = 1 }) {
                                Text("グループ")
                                    .font(.subheadline).fontWeight(.bold)
                                    .foregroundColor(selectedTab == 1 ? .black : .white)
                                    .frame(maxWidth: .infinity).padding(.vertical, 10)
                                    .background(selectedTab == 1 ? Color.white : Color.white.opacity(0.08))
                                    .cornerRadius(20)
                            }
                        }
                        .padding(.horizontal).padding(.bottom, 12)

                        if selectedTab == 0 {
                        // 2. 友人リスト (既存ロジック)
                        VStack(spacing: 12) {
                            // Active Users (Tuning Out)
                            if !viewModel.activeUsers.isEmpty {
                                Text("Tuneout中．．．")
                                    .font(.title3.weight(.bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal)
                                    .padding(.bottom, 4)
                                
                                ForEach(viewModel.activeUsers, id: \.email) { user in
                                    NavigationLink(destination:
                                        FriendsProfileView(user: user)
                                            .environmentObject(uiState)
                                    ) {
                                        FriendRowView(user: user, isOnline: true)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            // Inactive Users (Offline)
                            if !viewModel.inactiveUsers.isEmpty {
                                Text("オフライン")
                                    .font(.title3.weight(.bold))
                                    .foregroundColor(.white)
                                    .padding(.horizontal)
                                    .padding(.top, 20)
                                    .padding(.bottom, 4)
                                
                                ForEach(viewModel.inactiveUsers, id: \.email) { user in
                                    NavigationLink(destination:
                                        FriendsProfileView(user: user)
                                            .environmentObject(uiState)
                                    ) {
                                        FriendRowView(user: user, isOnline: false)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            if viewModel.activeUsers.isEmpty && viewModel.inactiveUsers.isEmpty {
                                Text("フレンドの誰もTuneout中ではありません")
                                    .foregroundColor(.subtleGray)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.top, 20)
                            }
                        }
                        .padding(.horizontal)
                        
                        // 3. Find Communities (ID検索機能)
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Find Communities")
                                .font(.title2.weight(.bold))
                                .foregroundColor(.white)
                            
                            // 検索バー
                            HStack(spacing: 0) {
                                Button(action: {
                                    Task { await performSearch() }
                                }) {
                                    Image(systemName: "magnifyingglass")
                                        .foregroundColor(.subtleGray)
                                        .padding(.leading, 16)
                                        .padding(.vertical, 16)
                                }
                                .disabled(searchText.isEmpty || isSearching)

                                TextField("Search by ID...", text: $searchText)
                                    .padding(.vertical, 16)
                                    .padding(.horizontal, 12)
                                    .foregroundColor(.white)
                                    .tint(.white)
                                    .autocapitalization(.none)
                                    .submitLabel(.search)
                                    .onSubmit {
                                        Task { await performSearch() }
                                    }
                                
                                if isSearching {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .padding(.trailing, 16)
                                }
                            }
                            .background(Color.cardBackground)
                            .cornerRadius(.infinity)
                        }
                        .padding(.horizontal)
                        .padding(.top, 32)
                        } // end フレンドタブ
                        else {
                            GroupsListView(groupViewModel: groupViewModel, showCreateGroup: $showCreateGroup)
                                .padding(.top, 8)
                        }
                    }
                    .padding(.top, 24)
                }
                .navigationBarHidden(true)
                
                // 検索成功時の自動遷移
                .navigationDestination(isPresented: $navigateToSearchResult) {
                    if let user = foundUser {
                        FriendsProfileView(user: user)
                            .environmentObject(uiState)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            viewModel.fetchFollowedUsers()
            Task { await groupViewModel.fetchMyGroups() }
        }
        .sheet(isPresented: $showCreateGroup) {
            CreateGroupView(groupViewModel: groupViewModel)
        }
        .dismissKeyboardOnTap()
        
        // エラーアラート
        .alert("User Not Found", isPresented: $showErrorAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    // MARK: - 検索実行ロジック
    private func performSearch() async {
        guard !searchText.isEmpty else { return }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        
        isSearching = true
        showErrorAlert = false
        foundUser = nil
        
        let targetID = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let db = Firestore.firestore()
        
        do {
            let docRef = db.collection("users").document(targetID)
            let document = try await docRef.getDocument()
            
            if document.exists {
                let user = try document.data(as: UserProfile.self)
                self.foundUser = user
                self.navigateToSearchResult = true
            } else {
                self.errorMessage = "ID: \(targetID) が見つかりませんでした。"
                self.showErrorAlert = true
            }
        } catch {
            self.errorMessage = "検索中にエラーが発生しました。\n\(error.localizedDescription)"
            self.showErrorAlert = true
        }
        
        isSearching = false
    }
}

// MARK: - 友人リストの各行 (デザイン部品)
struct FriendRowView: View {
    let user: UserProfile
    let isOnline: Bool
    
    @State private var remainingTimeText: String = ""
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        HStack(spacing: 16) {
            FriendFriendFriendAvatarView(user: user, isOnline: isOnline)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(user.display_name)
                    .font(.headline.weight(.bold))
                    .foregroundColor(.white)
                
                if isOnline {
                    Text("Tuning中")
                        .font(.subheadline)
                        .foregroundColor(.statusGreen)
                } else {
                    Text("オフライン")
                        .font(.subheadline)
                        .foregroundColor(.subtleGray)
                }
            }
            
            Spacer()
            
            if isOnline {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(remainingTimeText)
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
        .onReceive(timer) { _ in
            if isOnline { updateRemainingTime() }
        }
        .onAppear {
            if isOnline { updateRemainingTime() }
        }
    }
    
    private func updateRemainingTime() {
        guard let endTime = user.TuneTime?.dateValue() else {
            remainingTimeText = "--:--:--"
            return
        }
        let remainingSeconds = endTime.timeIntervalSince(Date())
        if remainingSeconds > 0 {
            let hours = Int(remainingSeconds) / 3600
            let minutes = (Int(remainingSeconds) % 3600) / 60
            let seconds = Int(remainingSeconds) % 60
            remainingTimeText = String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            remainingTimeText = "00:00:00"
        }
    }
}

// MARK: - アバターとオンラインインジケータ (デザイン部品)
struct FriendAvatarView: View {
    let user: UserProfile
    let isOnline: Bool
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            AsyncImage(url: URL(string: user.icon_url)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Image(systemName: "person.circle.fill")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.gray)
                }
            }
            .frame(width: 48, height: 48)
            .background(Color.subtleGray.opacity(0.3))
            .clipShape(Circle())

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



