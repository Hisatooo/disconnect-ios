import SwiftUI
import Firebase
import FirebaseAuth

// MARK: - メイン画面
struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var selectedTabIndex = 0
    @State private var isShowingSettings = false
    @State private var isShowingPostComposer = false

    // ▼▼▼ 修正1: 遷移の状態管理を親で行う（プロフィール用とポスト詳細用） ▼▼▼
    @State private var navigationUser: UserProfile? // プロフィール遷移用
    @State private var navigationPost: Post?        // ポスト詳細遷移用

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            NavigationStack {
                VStack(spacing: 0) {
                    // カスタムタブバー
                    TopTabBarView(selectedTabIndex: $selectedTabIndex)
                    
                    // タブコンテンツ
                    TabView(selection: $selectedTabIndex) {
                        TimelineView(
                            posts: viewModel.recommendedPosts,
                            viewModel: viewModel,
                            // アクションを伝達
                            onProfileTap: { user in navigationUser = user },
                            onPostTap: { post in navigationPost = post }
                        )
                        .tag(0)
                        
                        TimelineView(
                            posts: viewModel.followingPosts,
                            viewModel: viewModel,
                            // アクションを伝達
                            onProfileTap: { user in navigationUser = user },
                            onPostTap: { post in navigationPost = post }
                        )
                        .tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
                .background(Color.appBackground.ignoresSafeArea())
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    // MARK: 左側：設定ボタン
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: { isShowingSettings = true }) {
                            Image(systemName: "gearshape.fill")
                                .foregroundColor(.white)
                        }
                    }
                    
                    // MARK: 中央：Homeタイトル（タップで更新）
                    ToolbarItem(placement: .principal) {
                        Button(action: {
                            let generator = UIImpactFeedbackGenerator(style: .medium)
                            generator.impactOccurred()
                            
                            Task {
                                await viewModel.fetchAllData()
                            }
                        }) {
                            Text("Home")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                        }
                    }

                    // MARK: 右側：通知ボタン
                    ToolbarItem(placement: .navigationBarTrailing) {
                        NavigationLink(destination: NotificationView()) {
                            Image(systemName: "bell")
                                .foregroundColor(.white)
                        }
                    }
                }
                .toolbarColorScheme(.dark, for: .navigationBar)
                .sheet(isPresented: $isShowingSettings) {
                    SettingsView()
                }
                
                // ▼▼▼ 修正2: 遷移定義を一箇所にまとめる (警告解消) ▼▼▼
                
                // 1. プロフィール画面への遷移
                .navigationDestination(isPresented: Binding(
                    get: { navigationUser != nil },
                    set: { if !$0 { navigationUser = nil } }
                )) {
                    if let user = navigationUser {
                        FriendsProfileView(user: user)
                    }
                }
                
                // 2. ポスト詳細（コメント）画面への遷移
                .navigationDestination(isPresented: Binding(
                    get: { navigationPost != nil },
                    set: { if !$0 { navigationPost = nil } }
                )) {
                    if let post = navigationPost {
                        CommentView(post: post)
                    }
                }
            }
            
            // 新規投稿ボタン
            Button(action: { isShowingPostComposer = true }) {
                Image(systemName: "plus")
                    .font(.title.weight(.semibold))
                    .padding()
                    .background(LinearGradient(gradient: Gradient(colors: [.blue, .cyan]), startPoint: .topLeading, endPoint: .bottomTrailing))
                    .foregroundColor(.white)
                    .clipShape(Circle())
                    .shadow(color: .blue.opacity(0.5), radius: 10, y: 5)
            }
            .padding()
            .padding(.bottom, 100)
        }
        .sheet(isPresented: $isShowingPostComposer) {
            PostComposerView()
        }
    }
}

// MARK: - タイムライン制御ビュー
struct TimelineView: View {
    let posts: [Post]
    let viewModel: HomeViewModel
    
    // ▼▼▼ 修正3: 親から受け取るアクションを追加 ▼▼▼
    let onProfileTap: (UserProfile) -> Void
    let onPostTap: (Post) -> Void
    
    var body: some View {
        ZStack {
            if posts.isEmpty {
                EmptyTimelineView()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(posts) { post in
                            PostRowView(
                                post: post,
                                viewModel: viewModel,
                                onProfileTap: onProfileTap,
                                onPostTap: onPostTap // バケツリレー
                            )
                            .id(post.id)
                            
                            Divider()
                                .background(Color.gray.opacity(0.3))
                        }
                        
                        if viewModel.isLoadingMore {
                            HStack {
                                Spacer()
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .padding()
                                Spacer()
                            }
                        }
                    }
                    .padding(.bottom, 80)
                }
                .refreshable {
                    await viewModel.fetchAllData()
                }
            }
        }
        .background(Color.appBackground)
    }
}

// MARK: - 空のタイムライン表示
struct EmptyTimelineView: View {
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            ZStack {
                Circle()
                    .fill(LinearGradient(gradient: Gradient(colors: [.blue.opacity(0.3), .purple.opacity(0.3)]), startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 100, height: 100)
                Image(systemName: "bubble.left.and.bubble.right")
                    .font(.system(size: 40))
                    .foregroundColor(.white.opacity(0.8))
            }
            VStack(spacing: 8) {
                Text("投稿はまだありません")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                Text("フォローしているユーザーの投稿が\nここに表示されます")
                    .font(.subheadline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.appBackground)
    }
}

// MARK: - 投稿の行 (セル) ビュー
struct PostRowView: View {
    let post: Post
    @ObservedObject var viewModel: HomeViewModel
    
    @State private var isLiked = false
    @State private var likeCount: Int
    
    // 親から受け取るアクション
    let onProfileTap: (UserProfile) -> Void
    let onPostTap: (Post) -> Void
    
    init(post: Post, viewModel: HomeViewModel, onProfileTap: @escaping (UserProfile) -> Void, onPostTap: @escaping (Post) -> Void) {
        self.post = post
        self.viewModel = viewModel
        self.onProfileTap = onProfileTap
        self.onPostTap = onPostTap
        
        _likeCount = State(initialValue: post.like)
        
        if let id = post.id {
            _isLiked = State(initialValue: viewModel.likedPostIDs.contains(id))
        } else {
            _isLiked = State(initialValue: false)
        }
    }
    
    var body: some View {
        // ▼▼▼ 修正4: 行全体をボタン化し、タップ時に onPostTap を呼ぶ（NavigationLink削除） ▼▼▼
        Button(action: {
            onPostTap(post)
        }) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    
                    // アイコン (タップでプロフィールへ)
                    ProfileImageView(user: post.author)
                        .frame(width: 48, height: 48)
                        .contentShape(Circle())
                        .onTapGesture {
                            if let user = post.author {
                                onProfileTap(user)
                            }
                        }
                    
                    VStack(alignment: .leading, spacing: 6) {
                        // ユーザー名と投稿日時
                        HStack(spacing: 6) {
                            // 名前 (タップでプロフィールへ)
                            Text(post.author?.display_name ?? "読み込み中...")
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .onTapGesture {
                                    if let user = post.author {
                                        onProfileTap(user)
                                    }
                                }
                            
                            Text("@\(post.author?.id ?? "")")
                                .font(.caption)
                                .foregroundColor(.gray)
                                .lineLimit(1)
                            
                            Text("・")
                                .foregroundColor(.gray)
                            
                            Text(post.postDate.dateValue().toRelativeString())
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            
                            Spacer()
                            
                            // ▼▼▼ 修正5: 3点リーダーを Menu に変更 ▼▼▼
                            Menu {
                                // プロフィール表示オプション
                                Button(action: {
                                    if let user = post.author {
                                        onProfileTap(user)
                                    }
                                }) {
                                    Label("プロフィールを表示する", systemImage: "person.circle")
                                }
                                
                                // 必要であれば他のメニュー（通報など）もここに追加可能
                                if post.userID == Auth.auth().currentUser?.uid {
                                Button(role: .destructive, action: {
                                    Task { await viewModel.deletePost(post: post) }
                                }) {
                                    Label("投稿を削除", systemImage: "trash")
                                }
                                Divider()
                            }
                            Button(role: .destructive, action: {
                                    // 通報などの処理
                                }) {
                                    Label("報告する", systemImage: "exclamationmark.bubble")
                                }
                                
                            } label: {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                    .padding(8)
                            }
                            // 行全体のタップイベントと競合しないよう、HighPriorityGestureまたは独立したイベントとして扱うための設定
                            // Menuは通常Buttonの中に置くと競合するが、iOSのMenuは比較的うまく動く。
                            // 念のためボタンスタイルを適用
                            .buttonStyle(PlainButtonStyle())
                        }
                        
                        HStack(alignment: .bottom, spacing: 8) {
                            // 投稿本文
                            Text(post.body)
                                .foregroundColor(.white)
                                .font(.body)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // いいねボタン (onTapGestureで独立させる)
                            LikeButton(isLiked: $isLiked, likeCount: $likeCount, onToggle: toggleLike)
                                .onTapGesture {
                                    toggleLike()
                                }
                        }
                        .padding(.vertical, 2)
                        
                        if let timeString = post.time, !timeString.isEmpty {
                            DetoxTimeCard(
                                timeString: timeString.toTimeFormat()
                            )
                            .padding(.top, 4)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .contentShape(Rectangle()) // コンテンツの空白部分もタップ可能に
        }
        .buttonStyle(ScalableListRowStyle()) // 押下時の縮小アニメーション
        .onChange(of: viewModel.likedPostIDs) { _, newIDs in
            if let id = post.id {
                isLiked = newIDs.contains(id)
            }
        }
    }
    
    private func toggleLike() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            isLiked.toggle()
            likeCount += isLiked ? 1 : -1
        }
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        Task {
            await viewModel.toggleLike(post: post)
        }
    }
}

// MARK: - 修正用: 押下時のアニメーション用ボタンスタイル
struct ScalableListRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Color.white.opacity(configuration.isPressed ? 0.05 : 0))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: - デトックス時間表示用カード
struct DetoxTimeCard: View {
    let timeString: String
    var body: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "clock")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.black)
                    .frame(width: 24, height: 24)
                    .background(Color.white.opacity(0.8))
                    .clipShape(Circle())
                Text("前回のデトックス時間")
                    .font(.footnote)
                    .fontWeight(.semibold)
                    .foregroundColor(.white.opacity(0.9))
            }
            Spacer()
            Text(timeString)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white)
                .clipShape(Capsule())
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(hex: "2C3E50").opacity(0.8))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1))
        )
    }
}

// MARK: - プロフィール画像ビュー
struct ProfileImageView: View {
    let user: UserProfile?
    var body: some View {
        ZStack {
            if let config = user?.avatarConfig {
                AvatarView(config: config, size: 48)
                    .clipShape(Circle())
            } else if let iconUrl = user?.icon_url, !iconUrl.isEmpty, let url = URL(string: iconUrl) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().interpolation(.medium).aspectRatio(contentMode: .fill).clipShape(Circle())
                    case .failure, .empty:
                        fallbackImage
                    @unknown default:
                        fallbackImage
                    }
                }
            } else {
                fallbackImage
            }
        }
        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
    }
    var fallbackImage: some View {
        Circle()
            .fill(LinearGradient(gradient: Gradient(colors: [.blue.opacity(0.6), .purple.opacity(0.6)]), startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(Image(systemName: "person.fill").font(.system(size: 24)).foregroundColor(.white))
    }
}

// MARK: - 上部カスタムタブバー
struct TopTabBarView: View {
    @Binding var selectedTabIndex: Int
    let tabs = ["全体", "フォロー中"]
    @Namespace private var animation
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs.indices, id: \.self) { index in
                Button(action: {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        selectedTabIndex = index
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }) {
                    VStack(spacing: 8) {
                        Text(tabs[index])
                            .font(.headline)
                            .fontWeight(selectedTabIndex == index ? .bold : .semibold)
                            .foregroundColor(selectedTabIndex == index ? .white : .gray)
                            .scaleEffect(selectedTabIndex == index ? 1.05 : 1.0)
                        
                        if selectedTabIndex == index {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(LinearGradient(gradient: Gradient(colors: [.blue, .cyan]), startPoint: .leading, endPoint: .trailing))
                                .frame(height: 3)
                                .matchedGeometryEffect(id: "underline", in: animation)
                        } else {
                            Color.clear.frame(height: 3)
                        }
                    }
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
            }
        }
        .background(Color.appBackground.shadow(color: .black.opacity(0.1), radius: 2, y: 2))
    }
}

// 共通の背景色定義
extension Color {
    static let appBackground = Color.black
}

// MARK: - 日時表示フォーマット用の拡張
extension Date {
    func toRelativeString() -> String {
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.minute, .hour, .day, .weekOfMonth, .month, .year], from: self, to: now)
        
        if let year = components.year, year >= 1 {
            return "\(year)年前"
        }
        if let month = components.month, month >= 1 {
            return "\(month)ヶ月前"
        }
        if let week = components.weekOfMonth, week >= 1 {
            return "\(week)週間前"
        }
        if let day = components.day, day >= 1 {
            return "\(day)日前"
        }
        if let hour = components.hour, hour >= 1 {
            return "\(hour)時間前"
        }
        if let minute = components.minute, minute >= 1 {
            return "\(minute)分前"
        }
        return "たった今"
    }
}

#Preview {
    HomeView()
}
