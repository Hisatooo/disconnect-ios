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
                let userId = posts[i].userID
                posts[i].author = userMap[userId]
            }

            self.recommendedPosts = posts
            
        } catch {
            print("🚨 DEBUG: おすすめ投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
    // MARK: - フォロー中投稿の取得
    private func fetchFollowingPosts() async {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        
        do {
            let currentUserSnapshot = try await db.collection("users").document(currentUserID).getDocument()
            let currentUserProfile = try currentUserSnapshot.data(as: UserProfile.self)
            
            var idsToFetch = currentUserProfile.friends ?? []
            if !idsToFetch.contains(currentUserID) {
                idsToFetch.append(currentUserID)
            }
            
            guard !idsToFetch.isEmpty else {
                self.followingPosts = []
                return
            }
            
            let chunkSize = 30
            var allPosts: [Post] = []
            
            try await withThrowingTaskGroup(of: [Post].self) { group in
                for i in stride(from: 0, to: idsToFetch.count, by: chunkSize) {
                    let end = min(i + chunkSize, idsToFetch.count)
                    let chunk = Array(idsToFetch[i..<end])
                    
                    group.addTask {
                        let snapshot = try await self.db.collection("posts")
                            .whereField("userID", in: chunk)
                            .order(by: "Posts", descending: true)
                            .limit(to: 20)
                            .getDocuments()
                        
                        return try snapshot.documents.compactMap { try $0.data(as: Post.self) }
                    }
                }
                
                for try await posts in group {
                    allPosts.append(contentsOf: posts)
                }
            }
            
            allPosts.sort { $0.postDate.dateValue() > $1.postDate.dateValue() }
            
            let users = await fetchUsers(for: allPosts)
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in
                user.id.map { ($0, user) }
            })
            
            for i in 0..<allPosts.count {
                let userId = allPosts[i].userID
                allPosts[i].author = userMap[userId]
            }
            
            self.followingPosts = allPosts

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
            return []
        }
    }
}
