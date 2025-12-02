import SwiftUI
import FirebaseFirestore
import FirebaseAuth

@MainActor
class HomeViewModel: ObservableObject {
    @Published var recommendedPosts: [Post] = []
    @Published var followingPosts: [Post] = []
    
    private var db = Firestore.firestore()

    init() {
        Task {
            await fetchAllData()
        }
    }

    func fetchAllData() async {
        // おすすめ投稿とフォロー中投稿の取得を並列で実行
        async let recommended: () = fetchRecommendedPosts()
        async let following: () = fetchFollowingPosts()
        _ = await [recommended, following]
    }

    // MARK: - おすすめ投稿の取得
    private func fetchRecommendedPosts() async {
        do {
            let snapshot = try await db.collection("posts")
                .order(by: "Posts", descending: true) // PostモデルのCodingKeysで "Posts" -> postDate になっています
                .limit(to: 20)
                .getDocuments()
            
            // ドキュメントをPostオブジェクトにデコード
            var posts = try snapshot.documents.compactMap {
                try $0.data(as: Post.self)
            }
            
            // 投稿に対応するユーザー情報を取得
            let users = await fetchUsers(for: posts)
            
            // ユーザーIDをキーにした辞書を作成 (User -> UserProfile)
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in
                user.id.map { ($0, user) }
            })
            
            // 各投稿に著者情報を紐付け
            for i in 0..<posts.count {
                // authorIdの確認は不要です。userIDを使ってマッピングするだけでOK
                posts[i].author = userMap[posts[i].userID]
            }

            self.recommendedPosts = posts
            print("✅ [おすすめ] ポストの受信完了。件数: \(posts.count)件")
            
        } catch {
            print("🚨 DEBUG: おすすめ投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
    // MARK: - フォロー中投稿の取得
    private func fetchFollowingPosts() async {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        
        do {
            // フォロー中のユーザーIDリストを取得
            let friendIDsSnapshot = try await db.collection("users").document(currentUserID).collection("friends").getDocuments()
            var idsToFetch = friendIDsSnapshot.documents.map { $0.documentID }
            idsToFetch.append(currentUserID) // 自分の投稿も表示に含める
            
            guard !idsToFetch.isEmpty else {
                self.followingPosts = []
                return
            }
            
            // Firestoreの 'in' クエリは最大30件までなので、超える場合は分割が必要
            // ここでは簡易的に最大30件に制限するか、チャンク処理を追加することを推奨します
            // 今回はエラー回避のため、先頭30件のみを使用する安全策をとります
            let safeIdsToFetch = Array(idsToFetch.prefix(30))
            
            // フォロー中ユーザーと自分の投稿を取得
            let snapshot = try await db.collection("posts")
                .whereField("userID", in: safeIdsToFetch)
                .order(by: "Posts", descending: true)
                .getDocuments()
            
            var posts = try snapshot.documents.compactMap {
                try $0.data(as: Post.self)
            }

            let users = await fetchUsers(for: posts)
            
            // User -> UserProfile
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in
                user.id.map { ($0, user) }
            })
            
            for i in 0..<posts.count {
                posts[i].author = userMap[posts[i].userID]
            }
            
            self.followingPosts = posts
            print("✅ [フォロー中] ポストの受信完了。件数: \(posts.count)件")

        } catch {
            print("🚨 DEBUG: フォロー中投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
    // MARK: - ユーザー情報の取得ヘルパー
    // 返り値を [User] から [UserProfile] に変更
    private func fetchUsers(for posts: [Post]) async -> [UserProfile] {
        guard !posts.isEmpty else { return [] }
        
        // 重複を除いたユーザーIDのリストを作成
        let userIDs = Array(Set(posts.map { $0.userID }))
        
        do {
            var fetchedUsers: [UserProfile] = []
            
            // IDリストを10個ずつのチャンクに分割してクエリを実行 ('in' クエリの制限対策)
            // strideを使って標準的なSwiftで分割処理を実装
            let chunkSize = 10
            for i in stride(from: 0, to: userIDs.count, by: chunkSize) {
                let end = min(i + chunkSize, userIDs.count)
                let chunk = Array(userIDs[i..<end])
                
                let usersSnapshot = try await db.collection("users")
                    .whereField(FieldPath.documentID(), in: chunk)
                    .getDocuments()
                
                // UserProfileとしてデコード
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
