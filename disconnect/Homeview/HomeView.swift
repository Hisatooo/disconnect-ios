import SwiftUI
import Firebase
import FirebaseAuth

// MARK: - メイン画面
struct HomeView: View {
    // 別ファイルで定義されたHomeViewModelを利用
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
                    
                    // タブコンテンツ（スワイプで切り替え可能）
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
                    // 左上：設定ボタン
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: {
                            isShowingSettings = true
                        }) {
                            Image(systemName: "gearshape.fill")
                                .foregroundColor(.white)
                        }
                    }
                    // 右上：通知ボタン
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        NavigationLink(destination: NotificationView()) {
                            Image(systemName: "bell")
                        }
                    }
                }
                .toolbarColorScheme(.dark, for: .navigationBar)
                .sheet(isPresented: $isShowingSettings) {
                    SettingsView() // 設定画面（別ファイル）
                }
            }
            
            // 右下の新規投稿ボタン（フローティング）
            Button(action: {
                isShowingPostComposer = true
            }) {
                Image(systemName: "plus")
                    .font(.title.weight(.semibold))
                    .padding()
                    .background(LinearGradient(gradient: Gradient(colors: [.blue, .cyan]), startPoint: .topLeading, endPoint: .bottomTrailing))
                    .foregroundColor(.white)
                    .clipShape(Circle())
                    .shadow(color: .blue.opacity(0.5), radius: 10, y: 5)
            }
            .padding()
            .padding(.bottom, 60) // タブバーの高さ分調整
        }
        // 新規投稿画面をシートで表示
        .sheet(isPresented: $isShowingPostComposer) {
            PostComposerView() // 別ファイルで定義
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
                            // 個別の投稿セル
                            PostRowView(post: post)
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                            
                            Divider()
                                .background(Color.gray.opacity(0.3))
                        }
                        
                        // 無限スクロール用のローディング表示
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
                    .padding(.bottom, 80) // フローティングボタンと被らないように余白
                }
                // 引っ張って更新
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
    @State private var isLiked = false
    @State private var likeCount: Int
    @State private var isPressed = false
    
    init(post: Post) {
        self.post = post
        _likeCount = State(initialValue: post.like)
    }
    
    var body: some View {
        // タップでコメント詳細画面へ遷移
        NavigationLink(destination: CommentView(post: post)) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 12) {
                    // プロフィール画像
                    ProfileImageView(user: post.author)
                        .frame(width: 48, height: 48)
                    
                    VStack(alignment: .leading, spacing: 6) {
                        // ユーザー名と投稿日時
                        HStack(spacing: 6) {
                            // 修正: Models.swiftに合わせて display_name を使用
                            Text(post.author?.display_name ?? "読み込み中...")
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                                .lineLimit(1)
                            
                            Text("・")
                                .foregroundColor(.gray)
                            
                            // タイムスタンプを相対時間で表示
                            Text(post.postDate.dateValue(), style: .relative)
                                .font(.subheadline)
                                .foregroundColor(.gray)
                            
                            Spacer()
                            
                            // メニューボタン（将来用）
                            Button(action: { /* アクションシートなどを表示 */ }) {
                                Image(systemName: "ellipsis")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                    .padding(8)
                            }
                        }
                        
                        // 投稿本文
                        Text(post.body)
                            .foregroundColor(.white)
                            .font(.body)
                            .padding(.vertical, 2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        // アクションボタン群（返信、リポスト、いいね、共有）
                        HStack(spacing: 0) {
                            // コメント数（Postモデルにないため一旦0固定）
                            ActionButton(iconName: "bubble.left", count: 0, color: .gray, action: {})
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // リポスト数（未実装）
                            ActionButton(iconName: "arrow.2.squarepath", count: 0, color: .gray, action: {})
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // いいねボタン
                            LikeButton(isLiked: $isLiked, likeCount: $likeCount, onToggle: toggleLike)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            // 共有ボタン（未実装）
                            Button(action: {}) {
                                Image(systemName: "square.and.arrow.up")
                                    .font(.system(size: 16))
                                    .foregroundColor(.gray)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(.top, 12)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .buttonStyle(PlainButtonStyle()) // NavigationLinkの標準ハイライトを無効化
        .background(Color.white.opacity(isPressed ? 0.05 : 0)) // カスタムハイライト
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
    
    // いいねのアクション
    private func toggleLike() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            isLiked.toggle()
            likeCount += isLiked ? 1 : -1
        }
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        // TODO: Firestoreへのいいね更新処理をここに実装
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
                            .resizable() // ここでリサイズ可能にする
                            .interpolation(.medium) // 画質を少し落としてメモリ節約
                            .aspectRatio(contentMode: .fill)
                            .clipShape(Circle())
                    case .failure, .empty:
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                            .overlay(Image(systemName: "person.fill").foregroundColor(.gray))
                    @unknown default:
                        Circle().fill(Color.gray.opacity(0.3))
                    }
                }
            } else {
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
        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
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

                        // 選択中のタブの下線アニメーション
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

