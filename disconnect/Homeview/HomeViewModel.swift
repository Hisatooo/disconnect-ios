import SwiftUI
import FirebaseFirestore
import FirebaseAuth

@MainActor
class HomeViewModel: ObservableObject {
    @Published var recommendedPosts: [Post] = []
    @Published var followingPosts: [Post] = []
    @Published var isLoadingMore = false
    
    private var db = Firestore.firestore()

    init() {
        Task {
            await fetchAllData()
        }
    }

    func fetchAllData() async {
        async let recommended: () = fetchRecommendedPosts()
        async let following: () = fetchFollowingPosts()
        _ = await [recommended, following]
    }

    // MARK: - おすすめ投稿の取得
    private func fetchRecommendedPosts() async {
        do {
            let snapshot = try await db.collection("posts")
                .order(by: "Posts", descending: true)
                .limit(to: 20)
                .getDocuments()
            
            var posts = try snapshot.documents.compactMap {
                try $0.data(as: Post.self)
            }
            
            let users = await fetchUsers(for: posts)
            
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in
                user.id.map { ($0, user) }
            })
            
            for i in 0..<posts.count {
                // 修正: as? String を削除（userIDはString型のため）
                let userId = posts[i].userID
                posts[i].author = userMap[userId]
            }

            self.recommendedPosts = posts
            print("✅ [おすすめ] ポストの受信完了。件数: \(posts.count)件")
            
        } catch {
            print("🚨 DEBUG: おすすめ投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
    // MARK: - フォロー中投稿の取得（30人制限撤廃版）
        private func fetchFollowingPosts() async {
            guard let currentUserID = Auth.auth().currentUser?.uid else { return }
            
            do {
                // 1. 自分のプロフィールから友達リスト（配列）を取得
                let currentUserSnapshot = try await db.collection("users").document(currentUserID).getDocument()
                let currentUserProfile = try currentUserSnapshot.data(as: UserProfile.self)
                
                var idsToFetch = currentUserProfile.friends ?? []
                
                // 自分の投稿も含める
                if !idsToFetch.contains(currentUserID) {
                    idsToFetch.append(currentUserID)
                }
                
                guard !idsToFetch.isEmpty else {
                    self.followingPosts = []
                    return
                }
                
                // 2. IDリストを30件ずつのチャンク（塊）に分割して、並列でクエリを実行
                // Firestoreの制限（inクエリは最大30件）を回避するための処理です
                let chunkSize = 30
                var allPosts: [Post] = []
                
                // TaskGroupを使って複数のクエリを同時に走らせる（高速化）
                try await withThrowingTaskGroup(of: [Post].self) { group in
                    for i in stride(from: 0, to: idsToFetch.count, by: chunkSize) {
                        let end = min(i + chunkSize, idsToFetch.count)
                        let chunk = Array(idsToFetch[i..<end])
                        
                        // 各チャンクごとにクエリを実行するタスクを追加
                        group.addTask {
                            let snapshot = try await self.db.collection("posts")
                                .whereField("userID", in: chunk)
                                .order(by: "Posts", descending: true)
                                .limit(to: 20) // 各グループから最新20件ずつ取ってくる
                                .getDocuments()
                            
                            return try snapshot.documents.compactMap { try $0.data(as: Post.self) }
                        }
                    }
                    
                    // 全てのクエリ結果を回収して1つの配列にまとめる
                    for try await posts in group {
                        allPosts.append(contentsOf: posts)
                    }
                }
                
                // 3. 全グループの投稿を「日付の新しい順」に並び替え直す
                // （別々のクエリで取ってきたため、順序がバラバラになっている可能性があるため）
                allPosts.sort { $0.postDate.dateValue() > $1.postDate.dateValue() }
                
                // 4. ユーザー情報を取得して紐付け
                let users = await fetchUsers(for: allPosts)
                let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in
                    user.id.map { ($0, user) }
                })
                
                for i in 0..<allPosts.count {
                    let userId = allPosts[i].userID
                    allPosts[i].author = userMap[userId]
                }
                
                // 5. 結果を反映
                self.followingPosts = allPosts
                print("✅ [フォロー中] \(idsToFetch.count)人の対象ユーザーから計\(allPosts.count)件の投稿を取得・統合しました")

            } catch {
                print("🚨 DEBUG: フォロー中投稿の取得エラー: \(error.localizedDescription)")
            }
        }
    // MARK: - ユーザー情報の取得ヘルパー
    private func fetchUsers(for posts: [Post]) async -> [UserProfile] {
        guard !posts.isEmpty else { return [] }
        
        let userIDs = Array(Set(posts.map { $0.userID }))
        
        do {
            var fetchedUsers: [UserProfile] = []
            
            let chunkSize = 10
            for i in stride(from: 0, to: userIDs.count, by: chunkSize) {
                let end = min(i + chunkSize, userIDs.count)
                let chunk = Array(userIDs[i..<end])
                
                guard !chunk.isEmpty else { continue }
                
                let usersSnapshot = try await db.collection("users")
                    .whereField(FieldPath.documentID(), in: chunk)
                    .getDocuments()
                
                let users = try usersSnapshot.documents.compactMap {
                    try $0.data(as: UserProfile.self)
                }
                fetchedUsers.append(contentsOf: users)
            }
            
            return fetchedUsers
        } catch {
            print("🚨 DEBUG: ユーザー情報の取得エラー: \(error.localizedDescription)")
            return []
        }
    }
}
