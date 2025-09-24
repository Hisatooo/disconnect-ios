//
//  HomeViewModel.swift
//  disconnect
//
//  Created by 牛嶋　叶志朗 on 2025/09/15.
//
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

    private func fetchRecommendedPosts() async {
        do {
            let snapshot = try await db.collection("posts")
                                      .order(by: "Posts", descending: true)
                                      .limit(to: 20)
                                      .getDocuments()
            
            // ドキュメントをPostオブジェクトにデコード
            var posts = try snapshot.documents.compactMap {
                try $0.data(as: Post.self)
            }
            
            // 投稿に対応するユーザー情報を取得
            let users = await fetchUsers(for: posts)
            // ユーザーIDをキーにした辞書を作成して、効率的にユーザーを検索できるようにする
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in user.id.map { ($0, user) } })
            
            // 各投稿に著者情報を紐付け
            for i in 0..<posts.count {
                posts[i].author = userMap[posts[i].userID]
            }

            self.recommendedPosts = posts
            print("✅ [おすすめ] ポストの受信完了。件数: \(posts.count)件")
            
        } catch {
            print("🚨 DEBUG: おすすめ投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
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
            
            // フォロー中ユーザーと自分の投稿を取得
            let snapshot = try await db.collection("posts")
                                      .whereField("userID", in: idsToFetch)
                                      .order(by: "Posts", descending: true)
                                      .getDocuments()
            
            var posts = try snapshot.documents.compactMap {
                try $0.data(as: Post.self)
            }

            let users = await fetchUsers(for: posts)
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in user.id.map { ($0, user) } })
            
            for i in 0..<posts.count {
                posts[i].author = userMap[posts[i].userID]
            }
            
            self.followingPosts = posts
            print("✅ [フォロー中] ポストの受信完了。件数: \(posts.count)件")

        } catch {
            print("🚨 DEBUG: フォロー中投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
    private func fetchUsers(for posts: [Post]) async -> [User] {
        guard !posts.isEmpty else { return [] }
        // 重複を除いたユーザーIDのリストを作成
        let userIDs = Set(posts.map { $0.userID })
        
        do {
            // Firestoreの'in'クエリは一度に30個までの要素しか受け付けないため、IDを分割する
            let chunks = userIDs.chunks(ofCount: 30)
            var fetchedUsers: [User] = []
            
            for chunk in chunks {
                let usersSnapshot = try await db.collection("users").whereField(FieldPath.documentID(), in: Array(chunk)).getDocuments()
                let users = try usersSnapshot.documents.compactMap {
                    try $0.data(as: User.self)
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

