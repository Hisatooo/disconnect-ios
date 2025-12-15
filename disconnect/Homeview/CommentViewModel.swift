import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

@MainActor
class CommentViewModel: ObservableObject {
    @Published var comments: [Comment] = []
    @Published var likedCommentIDs: Set<String> = []
    
    let post: Post
    private var db = Firestore.firestore()
    private var listenerRegistration: ListenerRegistration?
    
    init(post: Post) {
        self.post = post
        Task {
            await fetchLikedComments()
            startListening()
        }
    }
    
    deinit {
        listenerRegistration?.remove()
    }
    
    // MARK: - コメントのリアルタイム取得 (サブコレクション reply から)
    func startListening() {
        guard let postID = post.id else { return }
        
        // ▼▼▼ 修正: posts/[postID]/reply を参照するように変更 ▼▼▼
        let query = db.collection("posts").document(postID)
                      .collection("reply")
                      .order(by: "commentDate", descending: false)
        
        listenerRegistration = query.addSnapshotListener { [weak self] snapshot, error in
            guard let self = self else { return }
            if let error = error {
                print("Error listening to comments: \(error)")
                return
            }
            guard let documents = snapshot?.documents else { return }
            
            do {
                var newComments = try documents.compactMap { try $0.data(as: Comment.self) }
                
                // ユーザー情報の結合 (非同期で取得)
                Task {
                    newComments = await self.fetchUsersForComments(newComments)
                    let finalComments = newComments
                    await MainActor.run {
                        self.comments = finalComments
                    }
                }
            } catch {
                print("Error decoding comments: \(error)")
            }
        }
    }
    
    // MARK: - コメント投稿 (サブコレクション reply へ)
    func postComment(text: String) async {
        guard let uid = Auth.auth().currentUser?.uid,
              let postID = post.id,
              !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        
        let newComment = Comment(
            id: nil,
            postID: postID,
            userID: uid,
            body: text,
            commentDate: Timestamp(date: Date()),
            like: 0
        )
        
        do {
            // ▼▼▼ 修正: posts/[postID]/reply に追加 ▼▼▼
            try db.collection("posts").document(postID)
                  .collection("reply")
                  .addDocument(from: newComment)
            
            print("✅ Comment posted to subcollection 'reply'")
        } catch {
            print("Error posting comment: \(error)")
        }
    }
    
    // MARK: - いいね機能 (サブコレクション reply に対して)
    func toggleLike(comment: Comment) async {
        guard let commentID = comment.id,
              let postID = post.id, // 親の投稿IDが必要
              let uid = Auth.auth().currentUser?.uid else { return }
        
        let isLiked = likedCommentIDs.contains(commentID)
        
        // ユーザーのいいね履歴
        let userLikeRef = db.collection("users").document(uid)
                            .collection("likedComments").document(commentID)
        
        // ▼▼▼ 修正: 対象のコメントパスを変更 ▼▼▼
        let commentRef = db.collection("posts").document(postID)
                           .collection("reply").document(commentID)
        
        if isLiked {
            likedCommentIDs.remove(commentID)
        } else {
            likedCommentIDs.insert(commentID)
        }
        
        do {
            if isLiked {
                try await userLikeRef.delete()
                try await commentRef.updateData(["like": FieldValue.increment(Int64(-1))])
            } else {
                try await userLikeRef.setData([
                    "likedAt": Timestamp(date: Date()),
                    "postID": postID // 履歴用に親IDも持っておくと便利
                ])
                try await commentRef.updateData(["like": FieldValue.increment(Int64(1))])
            }
        } catch {
            print("Error toggling like: \(error)")
        }
    }
    
    // 自分がいいねしたコメントの取得
    func fetchLikedComments() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            let snapshot = try await db.collection("users").document(uid)
                .collection("likedComments").getDocuments()
            let ids = snapshot.documents.map { $0.documentID }
            self.likedCommentIDs = Set(ids)
        } catch {
            print("Error fetching liked comments: \(error)")
        }
    }
    
    // ユーザー情報の結合ヘルパー
    private func fetchUsersForComments(_ comments: [Comment]) async -> [Comment] {
        var updatedComments = comments
        let userIDs = Array(Set(comments.map { $0.userID }))
        if userIDs.isEmpty { return comments }
        
        do {
            var fetchedUsers: [UserProfile] = []
            let chunkSize = 10
            for i in stride(from: 0, to: userIDs.count, by: chunkSize) {
                let end = min(i + chunkSize, userIDs.count)
                let chunk = Array(userIDs[i..<end])
                let snapshot = try await db.collection("users").whereField(FieldPath.documentID(), in: chunk).getDocuments()
                let users = try snapshot.documents.compactMap { try $0.data(as: UserProfile.self) }
                fetchedUsers.append(contentsOf: users)
            }
            
            let userMap = Dictionary(uniqueKeysWithValues: fetchedUsers.compactMap { user in user.id.map { ($0, user) } })
            
            for i in 0..<updatedComments.count {
                let uid = updatedComments[i].userID
                updatedComments[i].author = userMap[uid]
            }
        } catch {
            print("Error fetching users for comments: \(error)")
        }
        return updatedComments
    }
}
