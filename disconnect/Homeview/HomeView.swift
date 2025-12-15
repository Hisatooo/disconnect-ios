import SwiftUI
import Firebase
import FirebaseAuth

// MARK: - メイン画面
struct HomeView: View {
    @StateObject private var viewModel = HomeViewModel()
    @State private var selectedTabIndex = 0
    @State private var isShowingSettings = false
    @State private var isShowingPostComposer = false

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
                            viewModel: viewModel
                        ).tag(0)
                        
                        TimelineView(
                            posts: viewModel.followingPosts,
                            viewModel: viewModel
                        ).tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
                .background(Color.appBackground.ignoresSafeArea())
                .navigationTitle("Home")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: { isShowingSettings = true }) {
                            Image(systemName: "gearshape.fill")
                                .foregroundColor(.white)
                        }
                    }
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        NavigationLink(destination: NotificationView()) {
                            Image(systemName: "bell")
                        }
                    }
                }
                .toolbarColorScheme(.dark, for: .navigationBar)
                .sheet(isPresented: $isShowingSettings) {
                    SettingsView()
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
            .padding(.bottom, 60)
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
    
    var body: some View {
        ZStack {
            if posts.isEmpty {
                EmptyTimelineView()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(posts) { post in
                            PostRowView(post: post, viewModel: viewModel)
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                            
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
    @State private var isPressed = false
    
    init(post: Post, viewModel: HomeViewModel) {
        self.post = post
        self.viewModel = viewModel
        
        // ▼ 初期値をセット
        _likeCount = State(initialValue: post.like)
        
        // ViewModelのリストに含まれているか確認して、初期状態(赤色かどうか)を決定
        if let id = post.id {
            _isLiked = State(initialValue: viewModel.likedPostIDs.contains(id))
        } else {
            _isLiked = State(initialValue: false)
        }
    }
    
    var body: some View {
        NavigationLink(destination: CommentView(post: post)) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    // プロフィール画像
                    ProfileImageView(user: post.author)
                        .frame(width: 48, height: 48)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        // ユーザー名と投稿日時
                        HStack(spacing: 6) {
                            Text(post.author?.display_name ?? "読み込み中...")
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .lineLimit(1)
                            
                            Text("@\(post.author?.id ?? "")")
                                .font(.caption)
                                .foregroundColor(.gray)
                                .lineLimit(1)
                            
                            Text("・")
                                .foregroundColor(.gray)
                            
                            Text(post.postDate.dateValue(), style: .relative)
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            
                            Spacer()
                            
                            Button(action: { /* メニュー */ }) {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                    .padding(8)
                            }
                        }
                        
                        // ▼▼▼ 修正箇所: 本文といいねボタンを横並びに配置 ▼▼▼
                        HStack(alignment: .bottom, spacing: 8) {
                            // 投稿本文
                            Text(post.body)
                                .foregroundColor(.white)
                                .font(.body)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading) // 左詰めにする
                            
                            // いいねボタン (本文の右側、デトックスタイムの上)
                            LikeButton(isLiked: $isLiked, likeCount: $likeCount, onToggle: toggleLike)
                        }
                        .padding(.vertical, 2)
                        
                        // デトックス時間カード (その下)
                        if let timeString = post.time, !timeString.isEmpty {
                            DetoxTimeCard(
                                timeString: timeString.toTimeFormat()
                            )
                            .padding(.top, 4)
                        }
                        // ▲▲▲▲▲▲
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .buttonStyle(PlainButtonStyle())
        .background(Color.white.opacity(isPressed ? 0.05 : 0))
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
        // ViewModelの変更を監視して、整合性を保つ
        .onChange(of: viewModel.likedPostIDs) { _, newIDs in
            if let id = post.id {
                isLiked = newIDs.contains(id)
            }
        }
    }
    
    // MARK: - いいね切り替えアクション
    private func toggleLike() {
        print("👆 DEBUG: HomeView Like Button Pressed for post: \(post.id ?? "unknown")")

        // 1. UIの即時反映 (Optimistic UI)
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            isLiked.toggle()
            likeCount += isLiked ? 1 : -1
        }
        
        // 2. 触覚フィードバック
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        // 3. ViewModel経由でデータベースを更新
        Task {
            await viewModel.toggleLike(post: post)
        }
    }
}

// MARK: - デトックス時間表示用カード
struct DetoxTimeCard: View {
    let timeString: String // "00:10"
    
    var body: some View {
        HStack {
            // 左側のアイコンとラベル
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
            
            // 右側の時間表示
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
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }
}

// MARK: - プロフィール画像ビュー
struct ProfileImageView: View {
    let user: UserProfile?
    
    var body: some View {
        ZStack {
            if let iconUrl = user?.icon_url, !iconUrl.isEmpty, let url = URL(string: iconUrl) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .interpolation(.medium)
                            .aspectRatio(contentMode: .fill)
                            .clipShape(Circle())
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
            .fill(
                LinearGradient(
                    gradient: Gradient(colors: [.blue.opacity(0.6), .purple.opacity(0.6)]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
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
                }
                .frame(maxWidth: .infinity)
            }
        }
        .background(Color.appBackground.shadow(color: .black.opacity(0.1), radius: 2, y: 2))
    }
}

// 共通の背景色定義
extension Color {
    static let appBackground = Color.black
}

#Preview {
   HomeView()
}
