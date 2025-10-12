// ファイル名: FriendsViewModel.swift

import Foundation
import FirebaseFirestore
import FirebaseAuth
import Combine

@MainActor
class FriendsViewModel: ObservableObject {
    
    @Published var followedUsers = [UserProfile]()
    @Published var activeUsers = [UserProfile]()
    @Published var inactiveUsers = [UserProfile]()
    
    private var cancellables = Set<AnyCancellable>()

    init() {
        // `followedUsers`配列が更新されたら、自動的にアクティブ/非アクティブの分類を行う
        $followedUsers
            .sink { [weak self] users in
                self?.classifyUsers(users)
            }
            .store(in: &cancellables)
    }
    
    /// ユーザーをアクティブか非アクティブかで分類する
    private func classifyUsers(_ users: [UserProfile]) {
        let now = Date()
        var active: [UserProfile] = []
        var inactive: [UserProfile] = []
        
        for user in users {
            // ▼▼▼ 修正箇所 ▼▼▼
            // ユーザーの'lastUpdated'が未来の時刻であればアクティブとみなす
            if let activeUntil = user.lastUpdated, activeUntil.dateValue() > now {
                active.append(user)
            } else {
                inactive.append(user)
            }
            // ▲▲▲ 修正箇所 ▲▲▲
        }
        
        self.activeUsers = active
        self.inactiveUsers = inactive
    }

    /// フォローしているユーザーの情報をFirestoreから取得する（async/await版）
    func fetchFollowedUsers() async {
        print("DEBUG: fetchFollowedUsers()が呼び出されました。")
        
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            print("DEBUG: エラー - 現在のユーザーUIDが取得できませんでした。ログアウト状態です。")
            return
        }
        
        let db = Firestore.firestore()
        
        do {
            // --- ステップ1: 自分のドキュメントからfriends配列を取得 ---
            let document = try await db.collection("users").document(currentUserId).getDocument()
            
            guard document.exists else {
                print("DEBUG: エラー - 自分のユーザードキュメントが見つかりません。(Path: users/\(currentUserId))")
                return
            }
            
            let friendUIDs = document.get("friends") as? [String] ?? []
            print("DEBUG: 取得した友達のUIDリスト: \(friendUIDs)")
            
            if friendUIDs.isEmpty {
                print("DEBUG: 友達リストが空のため、処理を終了します。")
                self.followedUsers = []
                return
            }
            
            // --- ステップ2: 取得したUID配列を使って、ユーザー情報を一括取得 ---
            let snapshot = try await db.collection("users").whereField(FieldPath.documentID(), in: friendUIDs).getDocuments()
            print("DEBUG: Firestoreから取得した友達ドキュメントの数: \(snapshot.documents.count)")
            
            // 取得したドキュメントをUserProfileモデルにデコード
            self.followedUsers = snapshot.documents.compactMap { doc -> UserProfile? in
                do {
                    return try doc.data(as: UserProfile.self)
                } catch {
                    print("DEBUG: 警告 - ドキュメントID \(doc.documentID) のデコードに失敗: \(error.localizedDescription)")
                    return nil
                }
            }
            
            print("DEBUG: 正常にデコードできたユーザー数: \(self.followedUsers.count)")
            
        } catch {
            print("DEBUG: エラー - 友達情報の取得中にエラーが発生しました: \(error.localizedDescription)")
        }
    }
}
