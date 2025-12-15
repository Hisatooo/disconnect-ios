import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

// MARK: - コメント表示画面
struct CommentView: View {
    let post: Post
    // ViewModelは別ファイル (CommentViewModel.swift) の定義を使用
    @StateObject private var viewModel: CommentViewModel
    @State private var commentText = ""
    @State private var showReplyComposer = false
    @Environment(\.dismiss) var dismiss
    
    init(post: Post) {
        self.post = post
        _viewModel = StateObject(wrappedValue: CommentViewModel(post: post))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // ▼ ここに時間の表示が含まれるよう修正しました
                    OriginalPostView(post: post)
                        .padding(.bottom, 8)
                    
                    Divider().background(Color.gray.opacity(0.5))
                    
                    if viewModel.comments.isEmpty {
                        VStack {
                            Spacer()
                            Text("まだコメントがありません")
                                .foregroundColor(.gray)
                                .padding(.top, 40)
                            Spacer()
                        }
                    } else {
                        ForEach(viewModel.comments) { comment in
                            // いいね状態とアクションを渡す
                            CommentRowView(
                                comment: comment,
                                isLiked: viewModel.likedCommentIDs.contains(comment.id ?? ""),
                                onLikeTap: {
                                    Task {
                                        await viewModel.toggleLike(comment: comment)
                                    }
                                }
                            )
                            Divider().background(Color.gray.opacity(0.3))
                        }
                    }
                }
            }
            
            CommentInputView(commentText: $commentText, onSend: {
                Task {
                    await viewModel.postComment(text: commentText)
                    commentText = ""
                }
            })
        }
        .background(Color.appBackground)
        .navigationTitle("コメント")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showReplyComposer = true }) {
                    Image(systemName: "square.and.pencil").foregroundColor(.blue)
                }
            }
        }
        .sheet(isPresented: $showReplyComposer) {
            ReplyComposerView(originalPost: post)
        }
    }
}

// MARK: - 元の投稿表示 (修正箇所: タイマー時間の表示を追加)
struct OriginalPostView: View {
    let post: Post
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ProfileImageView(user: post.author)
                .frame(width: 40, height: 40)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(post.author?.display_name ?? "読み込み中...")
                        .fontWeight(.bold).foregroundColor(.white)
                    Text("・\(post.postDate.dateValue(), style: .relative)")
                        .font(.subheadline).foregroundColor(.gray)
                }
                
                Text(post.body)
                    .foregroundColor(.white).font(.body).padding(.vertical, 4)
                
                // ▼▼▼ 追加: デトックス時間の表示 ▼▼▼
                if let timeString = post.time, !timeString.isEmpty {
                    DetoxTimeCard(timeString: timeString.toTimeFormat())
                        .padding(.top, 8)
                }
                // ▲▲▲▲▲▲
            }
        }
        .padding(.horizontal, 16).padding(.top, 12)
    }
}

// MARK: - コメント行
struct CommentRowView: View {
    let comment: Comment
    
    // 親から受け取る状態とアクション
    let isLiked: Bool
    let onLikeTap: () -> Void
    
    // ローカル状態（アニメーション・即時反映用）
    @State private var localIsLiked: Bool
    @State private var localLikeCount: Int
    
    // イニシャライザ
    init(comment: Comment, isLiked: Bool, onLikeTap: @escaping () -> Void) {
        self.comment = comment
        self.isLiked = isLiked
        self.onLikeTap = onLikeTap
        
        // 初期状態をセット
        _localIsLiked = State(initialValue: isLiked)
        _localLikeCount = State(initialValue: comment.like)
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ProfileImageView(user: comment.author)
                .frame(width: 32, height: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(comment.author?.display_name ?? "読み込み中...")
                        .fontWeight(.semibold).foregroundColor(.white)
                    Text("・\(comment.commentDate.dateValue(), style: .relative)")
                        .font(.caption).foregroundColor(.gray)
                }
                
                Text(comment.body)
                    .foregroundColor(.white).font(.subheadline)
                
                // アクションボタン
                HStack {
                    LikeButton(
                        isLiked: $localIsLiked,
                        likeCount: $localLikeCount,
                        onToggle: {
                            // 1. ログ出力
                            print("🔘 DEBUG: LikeButton Pressed (UI Update Start)")
                            
                            // 2. 触覚フィードバック
                            let generator = UIImpactFeedbackGenerator(style: .medium)
                            generator.impactOccurred()
                            
                            // 3. UIの即時更新 (Optimistic UI)
                            if localIsLiked {
                                localLikeCount -= 1
                                localIsLiked = false
                            } else {
                                localLikeCount += 1
                                localIsLiked = true
                            }
                            
                            // 4. 親(View) -> ViewModel へ通知
                            print("🔘 DEBUG: Calling onLikeTap()...")
                            onLikeTap()
                        }
                    )
                    Spacer()
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        // データ整合性のため、親のデータ(ViewModel)が更新されたらそれに合わせる
        .onChange(of: isLiked) { _, newValue in
            localIsLiked = newValue
        }
        .onChange(of: comment.like) { _, newValue in
            localLikeCount = newValue
        }
    }
}

// MARK: - コメント入力欄
struct CommentInputView: View {
    @Binding var commentText: String
    let onSend: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "person.circle.fill")
                .font(.system(size: 32)).foregroundColor(.gray)
            TextField("コメントを追加...", text: $commentText)
                .textFieldStyle(.plain).padding(10)
                .background(Color.gray.opacity(0.2)).cornerRadius(20).foregroundColor(.white)
            if !commentText.isEmpty {
                Button(action: onSend) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32)).foregroundColor(.blue)
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color.appBackground)
    }
}

#Preview {
    // ダミーのユーザー
    let dummyUser = UserProfile(
        id: "dummyUser1",
        display_name: "テストユーザー",
        created_at: Timestamp(date: Date()),
        email: "test@example.com",
        icon_url: "", // 空文字だとfallbackImageが表示されます
        age: 20,
        startTime: nil,
        lastUpdated: nil,
        TuneTime: nil,
        last_tunetime: "0130",
        longest: 120,
        sum_all: 500,
        sum_week: 100,
        fcmToken: nil,
        friends: [],
        bio: "自己紹介文です。"
    )
    
    // ダミーの投稿
    let dummyPost = Post(
        id: "dummyPost1",
        body: "これはプレビュー用のテスト投稿です。\nデトックス時間も表示されます。",
        like: 12,
        userID: "dummyUser1",
        postDate: Timestamp(date: Date()),
        time: "0130", // 1時間30分
        author: dummyUser
    )
    
    // プレビュー表示
    NavigationStack {
        CommentView(post: dummyPost)
    }
}
