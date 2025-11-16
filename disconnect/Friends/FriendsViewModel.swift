import Foundation
@preconcurrency import FirebaseFirestore
import FirebaseAuth
import Combine

@MainActor
class FriendsViewModel: ObservableObject {
    
    @Published var followedUsers = [UserProfile]()
    @Published var activeUsers = [UserProfile]()
    @Published var inactiveUsers = [UserProfile]()
    
    private var cancellables = Set<AnyCancellable>()

    init() {
        $followedUsers
            .sink { [weak self] users in
                self?.classifyUsers(users)
            }
            .store(in: &cancellables)
    }
    
    private func classifyUsers(_ users: [UserProfile]) {
        let now = Date() // ◀︎ 警告解消: now が使用されます
        var active: [UserProfile] = [] // ◀︎ 警告解消: active が使用されます
        var inactive: [UserProfile] = []
        
        for user in users {
            
            // ▼▼▼【ロジック修正】▼▼▼
            // 'TuneTime' (終了予定時刻) が存在し、かつ現在時刻より未来の場合
            if let tuneTime = user.TuneTime, tuneTime.dateValue() > now {
                active.append(user) // オンライン
            } else {
                inactive.append(user) // オフライン
            }
            // ▲▲▲【ロジック修正】▲▲▲
        }
        
        self.activeUsers = active
        self.inactiveUsers = inactive
    }

    
    @MainActor
    func fetchFollowedUsers() {
        // --- DEBUG 1: 関数が呼ばれたか確認 ---
        print("DEBUG: fetchFollowedUsers()が呼び出されました。")
        
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            print("DEBUG: エラー - 現在のユーザーUIDが取得できませんでした。ログアウト状態です。")
            return
        }
        print("DEBUG: 現在のユーザーUID: \(currentUserId)")
        
        let db = Firestore.firestore()
        
        Task {
            do {
                // --- ステップ1: 自分のドキュメントからfriends配列を取得 ---
                let document = try await db.collection("users").document(currentUserId).getDocument()
                
                guard document.exists else {
                    print("DEBUG: エラー - 自分のユーザードキュメントが見つかりません。(Path: users/\(currentUserId))")
                    return
                }
                
                let friendUIDs = document.get("friends") as? [String] ?? []
                // --- DEBUG 2: 友達のUIDリストが正しく取得できたか確認 ---
                print("DEBUG: 取得した友達のUIDリスト: \(friendUIDs)")
                
                if friendUIDs.isEmpty {
                    print("DEBUG: 友達リストが空のため、処理を終了します。")
                    self.followedUsers = []
                    return
                }
                
                // --- ステップ2: 取得したUID配列を使って、ユーザー情報を一括取得 ---
                let snapshot = try await db.collection("users").whereField(FieldPath.documentID(), in: friendUIDs).getDocuments()

                let documents = snapshot.documents
                // --- DEBUG 3: Firestoreから取得したドキュメント数を確認 ---
                print("DEBUG: Firestoreから取得した友達ドキュメントの数: \(documents.count)")
                
                self.followedUsers = documents.compactMap { doc -> UserProfile? in
                    let result = try? doc.data(as: UserProfile.self)
                    if result == nil {
                        print("DEBUG: 警告 - ドキュメントID \(doc.documentID) のデコードに失敗。UserProfileモデルとFirestoreのフィールドが一致していません。")
                    }
                    return result
                }
                
                // --- DEBUG 4: 最終的に表示されるユーザー数を確認 ---
                print("DEBUG: Tuning Outユーザー数: \(self.activeUsers.count)")
                print("DEBUG: Offlineユーザー数: \(self.inactiveUsers.count)")
                
            } catch {
                // エラーハンドリング
                print("DEBUG: エラー - Firestoreからのデータ取得に失敗: \(error.localizedDescription)")
            }
        }
    }
}

