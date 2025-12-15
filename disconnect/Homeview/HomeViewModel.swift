import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

@MainActor
class HomeViewModel: ObservableObject {
    @Published var recommendedPosts: [Post] = []
    @Published var followingPosts: [Post] = []
    @Published var isLoadingMore = false
    
    // 自分がいいねした投稿IDリスト
    @Published var likedPostIDs: Set<String> = []
    
    private var db = Firestore.firestore()
    
    init() {
        print("🏁 DEBUG: HomeViewModel init started")
        Task {
            await fetchUserLikedPosts()
            await fetchAllData()
        }
    }
    
    // MARK: - データ取得
    func fetchAllData() async {
        print("📡 DEBUG: fetchAllData started")
        isLoadingMore = true
        
        do {
            // ▼▼▼ 修正箇所 ▼▼▼
            // コレクション名: "posts" (小文字)
            // 並び替えフィールド: "Posts" (大文字)
            print("📡 DEBUG: Querying 'posts' collection ordered by 'Posts'...")
            
            let recommendedSnapshot = try await db.collection("posts")
                .order(by: "Posts", descending: true) // ← ここを Posts に修正
                .limit(to: 20)
                .getDocuments()
            
            print("✅ DEBUG: Query success. Documents found: \(recommendedSnapshot.documents.count)")
            
            if recommendedSnapshot.documents.isEmpty {
                print("⚠️ DEBUG: No posts found. (Collection: posts, Field: Posts)")
            }
            
            // 注意: Postモデル側で 'Posts' フィールドをデコードできるように CodingKeys が設定されている必要があります
            var posts = try recommendedSnapshot.documents.compactMap { try $0.data(as: Post.self) }
            
            // ユーザー情報の結合
            posts = await fetchUsersForPosts(posts)
            self.recommendedPosts = posts
            self.followingPosts = posts // フォロー機能実装後はここをフィルタリング等の処理に変えます
            
        } catch {
            print("🚨 DEBUG: Error fetching posts: \(error.localizedDescription)")
            // デコードエラー（CodingKeys不足など）の場合は詳細を出す
            print("🚨 DEBUG: Full Error: \(error)")
        }
        isLoadingMore = false
    }
    
    // ユーザー情報を結合するヘルパー関数
    private func fetchUsersForPosts(_ posts: [Post]) async -> [Post] {
        var updatedPosts = posts
        let userIDs = Array(Set(posts.map { $0.userID }))
        
        if userIDs.isEmpty { return posts }
        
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
            
            for i in 0..<updatedPosts.count {
                let uid = updatedPosts[i].userID
                updatedPosts[i].author = userMap[uid]
            }
        } catch {
            print("🚨 DEBUG: Error fetching users: \(error)")
        }
        return updatedPosts
    }
    
    // MARK: - 1. 自分がいいねした投稿リストの取得
    func fetchUserLikedPosts() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            let snapshot = try await db.collection("users").document(uid)
                .collection("likedPosts").getDocuments()
            
            let ids = snapshot.documents.map { $0.documentID }
            self.likedPostIDs = Set(ids)
            print("✅ DEBUG: Liked posts fetched: \(ids.count)")
        } catch {
            print("🚨 DEBUG: Failed to fetch liked posts: \(error.localizedDescription)")
        }
    }

    // MARK: - 2. いいね切り替え機能
    func toggleLike(post: Post) async {
        guard let postID = post.id else { return }
        guard let currentUid = Auth.auth().currentUser?.uid else { return }
        
        let isLiked = likedPostIDs.contains(postID)
        
        // 参照パス
        let userLikeDocRef = db.collection("users").document(currentUid)
                               .collection("likedPosts").document(postID)
        
        // ▼▼▼ 修正箇所: コレクション名は "posts" (小文字) ▼▼▼
        let postRef = db.collection("posts").document(postID)
        
        // ローカルの状態を更新
        if isLiked {
            likedPostIDs.remove(postID)
        } else {
            likedPostIDs.insert(postID)
        }
        
        do {
            if isLiked {
                // --- いいね解除 ---
                try await userLikeDocRef.delete()
                try await postRef.updateData(["like": FieldValue.increment(Int64(-1))])
            } else {
                // --- いいね登録 ---
                try await userLikeDocRef.setData(["likedAt": Timestamp(date: Date())])
                try await postRef.updateData(["like": FieldValue.increment(Int64(1))])
            }
        } catch {
            print("🚨 DEBUG: Firestore Write Error: \(error.localizedDescription)")
        }
    }
}
