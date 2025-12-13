//
//  Comment.swift
//  disconnect
//
//  Created by uk on 2025/12/11.
//


import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

// Models.swiftに変更を加えないため、ここにComment定義を追加
// すでにModels.swiftにある場合は削除してください
struct Comment: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    let postID: String
    let userID: String
    let body: String
    let commentDate: Timestamp
    
    // アプリ内で結合して使うためのプロパティ
    var author: UserProfile?
    
    enum CodingKeys: String, CodingKey {
        case id, postID, userID, body, commentDate
    }
}

// MARK: - コメント表示画面
struct CommentView: View {
    let post: Post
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
                            CommentRowView(comment: comment)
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

// MARK: - 元の投稿表示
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
            }
        }
        .padding(.horizontal, 16).padding(.top, 12)
    }
}

// MARK: - コメント行
struct CommentRowView: View {
    let comment: Comment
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
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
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

// MARK: - アクションボタン
struct ActionButton: View {
    let iconName: String
    let count: Int
    let color: Color
    let action: () -> Void
    @State private var isPressed = false
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { action() }
        }) {
            HStack(spacing: 4) {
                Image(systemName: iconName).font(.system(size: 16)).scaleEffect(isPressed ? 1.2 : 1.0)
                if count > 0 { Text("\(count)").font(.caption) }
            }
            .foregroundColor(color)
        }
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in isPressed = true }.onEnded { _ in isPressed = false })
    }
}

// MARK: - いいねボタン
struct LikeButton: View {
    @Binding var isLiked: Bool
    @Binding var likeCount: Int
    let onToggle: () -> Void
    @State private var isAnimating = false
    var body: some View {
        Button(action: {
            isAnimating = true; onToggle()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { isAnimating = false }
        }) {
            HStack(spacing: 4) {
                ZStack {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.system(size: 16)).foregroundColor(isLiked ? .red : .gray).scaleEffect(isAnimating ? 1.3 : 1.0)
                    if isAnimating && isLiked {
                        Image(systemName: "heart.fill").font(.system(size: 16)).foregroundColor(.red).scaleEffect(1.5).opacity(0).animation(.easeOut(duration: 0.5), value: isAnimating)
                    }
                }
                if likeCount > 0 { Text("\(likeCount)").font(.caption).foregroundColor(isLiked ? .red : .gray) }
            }
        }
    }
}

// MARK: - コメントViewModel
@MainActor
class CommentViewModel: ObservableObject {
    @Published var comments: [Comment] = []
    let post: Post
    private var db = Firestore.firestore()
    
    init(post: Post) {
        self.post = post
        Task { await fetchComments() }
    }
    
    func fetchComments() async {
        guard let postID = post.id else { return }
        do {
            let snapshot = try await db.collection("comments")
                .whereField("postID", isEqualTo: postID)
                .order(by: "commentDate", descending: false)
                .getDocuments()
            
            var comments = try snapshot.documents.compactMap { try $0.data(as: Comment.self) }
            
            // ユーザー取得
            let userIDs = Array(Set(comments.map { $0.userID }))
            if !userIDs.isEmpty {
                var fetchedUsers: [UserProfile] = []
                let chunkSize = 10
                for i in stride(from: 0, to: userIDs.count, by: chunkSize) {
                    let end = min(i + chunkSize, userIDs.count)
                    let chunk = Array(userIDs[i..<end])
                    
                    let usersSnapshot = try await db.collection("users").whereField(FieldPath.documentID(), in: chunk).getDocuments()
                    fetchedUsers.append(contentsOf: try usersSnapshot.documents.compactMap { try $0.data(as: UserProfile.self) })
                }
                
                let userMap = Dictionary(uniqueKeysWithValues: fetchedUsers.compactMap { user in user.id.map { ($0, user) } })
                
                for i in 0..<comments.count {
                    // 修正: as? String を削除
                    let userId = comments[i].userID
                    comments[i].author = userMap[userId]
                }
            }
            self.comments = comments
        } catch { print("🚨 DEBUG: コメント取得エラー: \(error.localizedDescription)") }
    }
    
    func postComment(text: String) async {
        // 修正: guard文を分割して、Boolエラーを回避
        guard let postID = post.id else { return }
        guard let userID = Auth.auth().currentUser?.uid else { return }
        
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        
        do {
            let commentData: [String: Any] = [
                "postID": postID, "userID": userID,
                "body": trimmedText, "commentDate": Timestamp(date: Date())
            ]
            try await db.collection("comments").addDocument(data: commentData)
            
            if let postRef = post.id {
                try await db.collection("posts").document(postRef).updateData(["commentCount": FieldValue.increment(Int64(1))])
            }
            await fetchComments()
        } catch { print("🚨 DEBUG: コメント投稿エラー: \(error.localizedDescription)") }
    }
}