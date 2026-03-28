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
    
    // MARK: - データ取得 (全体制御)
    func fetchAllData() async {
        print("📡 DEBUG: fetchAllData started")
        isLoadingMore = true
        
        // おすすめ（全体）とフォロー中を並列で取得
        await withTaskGroup(of: Void.self) { group in
            // 1. おすすめ（全体）の取得
            group.addTask { @MainActor in
                await self.fetchRecommendedPosts()
            }
            
            // 2. フォロー中の取得
            group.addTask { @MainActor in
                await self.fetchFollowingPosts()
            }
        }
        
        isLoadingMore = false
    }
    
    // MARK: - おすすめ（全体）投稿の取得
    private func fetchRecommendedPosts() async {
        do {
            print("📡 DEBUG: Fetching Recommended Posts...")
            
            let snapshot = try await db.collection("posts")
                .order(by: "Posts", descending: true) // 日付順
                .limit(to: 20)
                .getDocuments()
            
            var posts = try snapshot.documents.compactMap { try $0.data(as: Post.self) }
            
            // ユーザー情報を結合
            posts = await fetchUsersForPosts(posts)
            // 非公開アカウントの投稿を除外
            posts = posts.filter { $0.author?.isPublic != false }
            self.recommendedPosts = posts
            
            print("✅ DEBUG: Recommended posts fetched: \(posts.count)")
            
        } catch {
            print("🚨 DEBUG: Error fetching recommended posts: \(error.localizedDescription)")
        }
    }
    
    // MARK: - フォロー中投稿の取得 (修正箇所)
    private func fetchFollowingPosts() async {
        guard let currentUid = Auth.auth().currentUser?.uid else {
            self.followingPosts = []
            return
        }
        
        do {
            // 1. 自分のユーザー情報を取得して friends 配列を取り出す
            let userDoc = try await db.collection("users").document(currentUid).getDocument()
            guard let friends = userDoc.data()?["friends"] as? [String], !friends.isEmpty else {
                print("ℹ️ DEBUG: Friends list is empty. No following posts.")
                self.followingPosts = []
                return
            }
            
            print("📡 DEBUG: Fetching Following Posts for friends: \(friends)")
            
            var allFetchedPosts: [Post] = []
            
            // 2. Firestoreの 'in' クエリは最大10個までなので、10個ずつのチャンクに分けて取得する
            let chunkedFriends = friends.chunked(into: 10)
            
            for chunk in chunkedFriends {
                // friendsに含まれるuserIDの投稿を取得
                let snapshot = try await db.collection("posts")
                    .whereField("userID", in: chunk)
                    .order(by: "Posts", descending: true)
                    .limit(to: 20) // 1チャンクあたりの取得制限
                    .getDocuments()
                
                let posts = try snapshot.documents.compactMap { try $0.data(as: Post.self) }
                allFetchedPosts.append(contentsOf: posts)
            }
            
            // 3. 全チャンクの結果をマージし、日付順に再ソートして上位20件に絞る
            // (チャンクごとに取得しているため、結合後の並び順を保証するため)
            allFetchedPosts.sort { $0.postDate.dateValue() > $1.postDate.dateValue() }
            if allFetchedPosts.count > 20 {
                allFetchedPosts = Array(allFetchedPosts.prefix(20))
            }
            
            // 4. ユーザー情報を結合
            allFetchedPosts = await fetchUsersForPosts(allFetchedPosts)
            self.followingPosts = allFetchedPosts
            
            print("✅ DEBUG: Following posts fetched: \(allFetchedPosts.count)")
            
        } catch {
            print("🚨 DEBUG: Error fetching following posts: \(error.localizedDescription)")
        }
    }
    
    // MARK: - ヘルパー: ユーザー情報の結合
    private func fetchUsersForPosts(_ posts: [Post]) async -> [Post] {
        var updatedPosts = posts
        let userIDs = Array(Set(posts.map { $0.userID }))
        
        if userIDs.isEmpty { return posts }
        
        do {
            var fetchedUsers: [UserProfile] = []
            // ユーザー取得も10件ずつチャンク処理 (whereField in の制限対策)
            let chunkedIDs = userIDs.chunked(into: 10)
            
            for chunk in chunkedIDs {
                let snapshot = try await db.collection("users")
                    .whereField(FieldPath.documentID(), in: chunk)
                    .getDocuments()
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

// MARK: - Extension: 配列の分割用
// FirestoreのIN句制限（最大10個）に対応するための拡張機能
extension Array {
    func chunked(into size: Int) -> [[Element]] {
        return stride(from: 0, to: count, by: size).map {
            Array(self[$0 ..< Swift.min($0 + size, count)])
        }
    }
}

// MARK: - 投稿削除（自分の投稿のみ）
extension HomeViewModel {
    func deletePost(post: Post) async {
        guard let postID = post.id,
              let currentUid = Auth.auth().currentUser?.uid,
              post.userID == currentUid else { return }
        do {
            try await db.collection("posts").document(postID).delete()
            self.recommendedPosts.removeAll { $0.id == postID }
            self.followingPosts.removeAll { $0.id == postID }
        } catch {
            print("🚨 Error deleting post: \(error)")
        }
    }
}
