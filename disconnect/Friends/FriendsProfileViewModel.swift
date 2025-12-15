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
                
                // 2. 申請済みか確認 (相手の friendRequests 配列)
                let targetUserDoc = try await db.collection("users").document(targetUid).getDocument()
                if let requestsArray = targetUserDoc.data()?["friendRequests"] as? [String],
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
                try await targetRef.updateData([
                    "friendRequests": FieldValue.arrayUnion([currentUid])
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
            
            // 処理中ステータスに変更（必要であれば）
            // self.friendStatus = .sendingRequest
            
            Task {
                do {
                    // -------------------------------------------------------------
                    // 相手の 'friendRequests' 配列から自分のUIDを削除 (arrayRemove)
                    // -------------------------------------------------------------
                    let targetRef = db.collection("users").document(targetUid)
                    
                    try await targetRef.updateData([
                        "friendRequests": FieldValue.arrayRemove([currentUid])
                    ])
                    
                    print("DEBUG: フレンド申請を取り消しました。")
                    
                    // ステータスを「友達ではない（申請可能）」に戻す
                    self.friendStatus = .notFriend
                    
                } catch {
                    print("DEBUG: 申請取り消しエラー: \(error.localizedDescription)")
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
                    // --- 既存ルームへ遷移 ---
                    print("DEBUG: 既存チャットルームへ遷移")
                    // ここでデコードに失敗する場合は、Firestore上のデータとChatモデルが一致していない可能性があります
                    // ChatListViewの定義に合わせてデコードを試みます
                    if let chat = try? existingRoom.data(as: Chat.self) {
                        self.navigateToChat = chat
                    } else {
                        print("DEBUG: Chatモデルのデコードに失敗しました。")
                    }
                    
                } else {
                    // --- 新規作成して遷移 ---
                    print("DEBUG: 新規チャットルーム作成")
                    
                    // Firestore保存用データ (created_atなどは保持しておきたい場合ここに入れる)
                    let newRoomData: [String: Any] = [
                        "joined": participants,
                        "created_at": Timestamp(date: Date()),
                        "updated_at": Timestamp(date: Date())
                        // lastMessage はまだ無いので保存しない（または null）
                    ]
                    
                    let newRoomRef = try await chatroomsRef.addDocument(data: newRoomData)
                    
                    // ▼▼▼ 修正箇所: Chatモデルの定義に合わせて初期化 ▼▼▼
                    let newChat = Chat(
                        id: newRoomRef.documentID,
                        joined: participants,
                        lastMessage: nil // 新規なのでメッセージはなし
                    )
                    // ▲▲▲▲▲▲
                    
                    self.navigateToChat = newChat
                }
            } catch {
                print("DEBUG: チャットルーム処理エラー: \(error.localizedDescription)")
            }
        }
    }
}
