import Foundation
import FirebaseAuth
import FirebaseFirestore

// @MainActor: メインスレッドでの実行を保証
@MainActor
class FriendsProfileViewModel: ObservableObject {
    
    private let db = Firestore.firestore()
    private var currentUserId: String?
    private var targetUser: UserProfile?
    
    // MARK: - View への状態通知用プロパティ
    @Published var friendStatus: FriendStatus = .unknown
    @Published var navigateToChat: Chat?

    enum FriendStatus {
        case unknown        // 初期状態
        case isFriend       // 既に友達
        case notFriend      // 友達ではない
        case requestSent    // 申請済み
        case sendingRequest // 申請処理中
        case error          // エラー
    }
    
    // MARK: - 初期化
    init() {
        guard let uid = Auth.auth().currentUser?.uid else {
            print("DEBUG: FriendsProfileViewModel - ログインしていません")
            return
        }
        self.currentUserId = uid
    }
    
    // MARK: - 1. ステータス確認ロジック
    func setTargetUserAndCheckStatus(user: UserProfile) {
        self.targetUser = user
        checkInitialStatus()
    }
    
    private func checkInitialStatus() {
        guard let currentUid = self.currentUserId, let targetUid = self.targetUser?.id else {
            self.friendStatus = .notFriend
            return
        }
        
        if currentUid == targetUid {
            self.friendStatus = .isFriend
            return
        }
        
        self.friendStatus = .unknown
        
        Task {
            do {
                // 1. 友達か確認 (自分の friends 配列)
                let currentUserDoc = try await db.collection("users").document(currentUid).getDocument()
                if let friendsArray = currentUserDoc.data()?["friends"] as? [String],
                   friendsArray.contains(targetUid) {
                    self.friendStatus = .isFriend
                    return
                }
                
                // 2. 申請済みか確認 (相手の friendsrequest 配列)
                let targetUserDoc = try await db.collection("users").document(targetUid).getDocument()
                
                // ▼▼▼ 修正: "friendRequests" -> "friendsrequest" ▼▼▼
                if let requestsArray = targetUserDoc.data()?["friendsrequest"] as? [String],
                   requestsArray.contains(currentUid) {
                    self.friendStatus = .requestSent
                } else {
                    self.friendStatus = .notFriend
                }
                
            } catch {
                print("DEBUG: ステータス確認エラー: \(error.localizedDescription)")
                self.friendStatus = .error
            }
        }
    }
    
    // MARK: - 2. フレンド申請ロジック
    func addFriendRequest() {
        guard let currentUid = self.currentUserId, let targetUid = self.targetUser?.id else { return }
        
        self.friendStatus = .sendingRequest
        
        Task {
            do {
                let targetRef = db.collection("users").document(targetUid)
                // ▼▼▼ 修正: "friendRequests" -> "friendsrequest" ▼▼▼
                try await targetRef.updateData([
                    "friendsrequest": FieldValue.arrayUnion([currentUid])
                ])
                print("DEBUG: フレンド申請成功")
                self.friendStatus = .requestSent
            } catch {
                print("DEBUG: フレンド申請エラー: \(error.localizedDescription)")
                self.friendStatus = .error
            }
        }
    }
    
    // MARK: - 4. フレンド申請キャンセル (Array Remove)
    func cancelFriendRequest() {
        guard let currentUid = self.currentUserId, let targetUid = self.targetUser?.id else { return }
        
        Task {
            do {
                let targetRef = db.collection("users").document(targetUid)
                
                // ▼▼▼ 修正: "friendRequests" -> "friendsrequest" ▼▼▼
                try await targetRef.updateData([
                    "friendsrequest": FieldValue.arrayRemove([currentUid])
                ])
                
                print("DEBUG: フレンド申請を取り消しました。")
                self.friendStatus = .notFriend
                
            } catch {
                print("DEBUG: 申請取り消しエラー: \(error.localizedDescription)")
                self.friendStatus = .error
            }
        }
    }
    
    // MARK: - 5. フレンド削除 (Unfriend)
        func removeFriend() {
            guard let myUid = currentUserId, let targetUid = targetUser?.id else { return }
            
            print("DEBUG: \(targetUid) とのフレンド解除処理を開始...")
            
            Task {
                do {
                    let batch = db.batch()
                    
                    let myRef = db.collection("users").document(myUid)
                    let targetRef = db.collection("users").document(targetUid)
                    
                    // 1. 自分の friends 配列から相手を削除
                    batch.updateData([
                        "friends": FieldValue.arrayRemove([targetUid])
                    ], forDocument: myRef)
                    
                    // 2. 相手の friends 配列から自分を削除
                    batch.updateData([
                        "friends": FieldValue.arrayRemove([myUid])
                    ], forDocument: targetRef)
                    
                    // コミット
                    try await batch.commit()
                    
                    print("DEBUG: ✅ フレンド解除完了")
                    
                    // ステータスを「友達ではない」に戻す
                    self.friendStatus = .notFriend
                    
                } catch {
                    print("DEBUG: ❌ フレンド解除エラー: \(error.localizedDescription)")
                    self.friendStatus = .error
                }
            }
        }
    
    
    // MARK: - 3. メッセージ（チャットルーム検索/作成）ロジック
    func findOrCreateChatroom() {
        guard let currentUid = self.currentUserId, let targetUid = self.targetUser?.id else { return }
        
        let chatroomsRef = db.collection("chatroom")
        let participants = [currentUid, targetUid].sorted()
        let query = chatroomsRef.whereField("joined", isEqualTo: participants)

        Task {
            do {
                let snapshot = try await query.getDocuments()
                
                if let existingRoom = snapshot.documents.first {
                    print("DEBUG: 既存チャットルームへ遷移")
                    if let chat = try? existingRoom.data(as: Chat.self) {
                        self.navigateToChat = chat
                    } else {
                        print("DEBUG: Chatモデルのデコードに失敗しました。")
                    }
                    
                } else {
                    print("DEBUG: 新規チャットルーム作成")
                    
                    let newRoomData: [String: Any] = [
                        "joined": participants,
                        "created_at": Timestamp(date: Date()),
                        "updated_at": Timestamp(date: Date())
                    ]
                    
                    let newRoomRef = try await chatroomsRef.addDocument(data: newRoomData)
                    
                    let newChat = Chat(
                        id: newRoomRef.documentID,
                        joined: participants,
                        lastMessage: nil
                    )
                    
                    self.navigateToChat = newChat
                }
            } catch {
                print("DEBUG: チャットルーム処理エラー: \(error.localizedDescription)")
            }
        }
    }
}
