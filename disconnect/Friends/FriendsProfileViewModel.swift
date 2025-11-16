import Foundation
import FirebaseAuth
import FirebaseFirestore

// @MainActor: このクラスのプロパティやメソッドは、メインスレッドで実行
@MainActor
class FriendsProfileViewModel: ObservableObject {
    
    // Firestore のデータベースインスタンス
    private let db = Firestore.firestore()
    // 現在ログイン中のユーザーのUID
    private var currentUserId: String?
    // プロフィール画面の対象ユーザー
    private var targetUser: UserProfile?
    
    // MARK: - View への状態通知用プロパティ
    
    // 友達ステータス
    @Published var friendStatus: FriendStatus = .unknown
    
    // メッセージ画面遷移用のChatオブジェクト
    @Published var navigateToChat: Chat?

    // 友達ステータスの定義
    enum FriendStatus {
        case unknown        // 初期状態（確認中）
        case isFriend       // 既に友達
        case notFriend      // 友達ではない（申請可能）
        case requestSent    // 申請済み（保留中）
        case sendingRequest // 申請処理中
        case error          // 申請失敗
    }
    
    // MARK: - 初期化
    
    init() {
        // 現在のユーザーUIDを取得してプロパティに保存
        guard let uid = Auth.auth().currentUser?.uid else {
            print("DEBUG: FriendsProfileViewModel - ログインしていません")
            return
        }
        self.currentUserId = uid
    }
    
    // MARK: - 1. ステータス確認ロジック
    
    /// Viewの onAppear から呼び出され、対象ユーザーをセットしてステータス確認を開始する
    func setTargetUserAndCheckStatus(user: UserProfile) {
        self.targetUser = user
        checkInitialStatus()
    }
    
    /// ログインユーザーと対象ユーザーの「友達ステータス」を確認する
    private func checkInitialStatus() {
        guard let currentUid = self.currentUserId, let targetUid = self.targetUser?.id else {
            print("DEBUG (Check Status): ユーザー情報が不十分なため .notFriend とします")
            self.friendStatus = .notFriend // ユーザー情報がなければ「友達ではない」とする
            return
        }
        
        // 自分自身のプロフィールを見ている場合は「友達」として扱う (ボタンを非表示にするため)
        if currentUid == targetUid {
            print("DEBUG (Check Status): 自分自身のプロフィールの為 .isFriend とします")
            self.friendStatus = .isFriend
            return
        }
        
        self.friendStatus = .unknown // 確認開始
        
        Task {
            do {
                // --- ▼▼▼ ★★★ 修正箇所 ★★★ ▼▼▼ ---
                // 1. 既に「友達」かどうかを確認
                // （サブコレクションではなく、自分の 'users' ドキュメント本体の 'friends' 配列を確認）
                print("--- 友達ステータス確認 開始 ---")
                print("DEBUG (Check 1): 友達かどうか確認します。")
                print("DEBUG (Check 1): Path: users/\(currentUid) (ドキュメントの 'friends' 配列を確認)")

                // 1. 自分の 'users' ドキュメントを取得
                let currentUserDocRef = db.collection("users").document(currentUid)
                let currentUserDoc = try await currentUserDocRef.getDocument()

                // 2. ドキュメントが存在し、'friends' フィールド（配列）があるか確認
                if currentUserDoc.exists, let friendsArray = currentUserDoc.data()?["friends"] as? [String] {
                    
                    // 3. 'friends' 配列に相手のUIDが含まれているか確認
                    if friendsArray.contains(targetUid) {
                        print("DEBUG (Check 1): 【成功】'friends'配列に相手のUID[\(targetUid)]が見つかりました。")
                        self.friendStatus = .isFriend
                        print("--- 友達ステータス確認 終了 (.isFriend) ---")
                        return // チェック終了
                    }
                }
                
                // --- ▲▲▲ ★★★ 修正箇所 ★★★ ▲▲▲ ---
                
                print("DEBUG (Check 1): 【失敗】'friends'配列に相手のUID[\(targetUid)]がありませんでした。")
                print("DEBUG (Check 2): 申請済みか確認します。")

                // 2. 「友達」でない場合、既に「申請済み」か確認
                let requestQuery = db.collection("friendRequests")
                    .whereField("fromUid", isEqualTo: currentUid)
                    .whereField("toUid", isEqualTo: targetUid)
                    .whereField("status", isEqualTo: "pending")
                
                let snapshot = try await requestQuery.getDocuments()
                
                if !snapshot.isEmpty {
                    print("DEBUG (Check 2): 【成功】'pending'のリクエストが見つかりました。")
                    self.friendStatus = .requestSent
                    print("--- 友達ステータス確認 終了 (.requestSent) ---")
                } else {
                    print("DEBUG (Check 2): 【失敗】'pending'のリクエストはありませんでした。")
                    self.friendStatus = .notFriend
                    print("--- 友達ステータス確認 終了 (.notFriend) ---")
                }
                
            } catch {
                print("DEBUG: 友達ステータスの確認に失敗: \(error.localizedDescription)")
                self.friendStatus = .error // エラー時は「エラー」状態に
                print("--- 友達ステータス確認 終了 (.error) ---")
            }
        }
    }
    
    // MARK: - 2. フレンド申請ロジック
    
    /// 「Add Friend」ボタンが押されたときに呼び出される
    func addFriendRequest() {
        guard let currentUid = self.currentUserId, let targetUid = self.targetUser?.id else {
            print("DEBUG: ログインしていないか、相手のUIDが見つかりません")
            self.friendStatus = .error
            return
        }
        
        // 申請処理中
        self.friendStatus = .sendingRequest
        
        Task {
            do {
                // `friendRequests` コレクションに新しいドキュメントを作成
                let requestRef = db.collection("friendRequests")
                let requestData: [String: Any] = [
                    "fromUid": currentUid,
                    "toUid": targetUid,
                    "status": "pending",
                    "created_at": Timestamp(date: Date())
                ]
                
                try await requestRef.addDocument(data: requestData)
                
                print("DEBUG: フレンド申請を送信しました。")
                // 状態を「申請済み」に更新
                self.friendStatus = .requestSent
            } catch {
                print("DEBUG: フレンド申請に失敗: \(error.localizedDescription)")
                self.friendStatus = .error
            }
        }
    }
    
    // MARK: - 3. メッセージ（チャットルーム検索/作成）ロジック
    
    /// 「Message」ボタンが押されたときに呼び出される
    func findOrCreateChatroom() {
        guard let currentUid = self.currentUserId, let targetUid = self.targetUser?.id else {
            print("DEBUG: ログインしていないか、相手のUIDが見つかりません")
            return
        }
        
        let chatroomsRef = db.collection("chatroom")
        let participants = [currentUid, targetUid].sorted()
        let query = chatroomsRef.whereField("joined", isEqualTo: participants)

        Task {
            do {
                let snapshot = try await query.getDocuments()
                
                if let existingRoom = snapshot.documents.first {
                    // --- 1. 既存ルームが見つかった場合 ---
                    print("DEBUG: 既存のチャットルームが見つかりました: \(existingRoom.documentID)")
                    let chat = try existingRoom.data(as: Chat.self)
                    self.navigateToChat = chat
                    
                } else {
                    // --- 2. 既存ルームがない場合（新規作成） ---
                    print("DEBUG: 新しいチャットルームを作成します。")
                    let newRoomData: [String: Any] = [
                        "joined": participants,
                        "created_at": Timestamp(date: Date()),
                        // "last_message" は最初のメッセージ送信時に設定されるため、ここでは不要
                    ]
                    
                    let newRoomRef = try await chatroomsRef.addDocument(data: newRoomData)
                    
                    // 新規 Chat オブジェクトをローカルで構築して遷移
                    let newChat = Chat(
                        id: newRoomRef.documentID,
                        joined: participants,
                        lastMessage: nil // 新規作成時は nil
                    )
                    self.navigateToChat = newChat
                }
            } catch {
                print("DEBUG: チャットルームの取得/作成に失敗: \(error.localizedDescription)")
            }
        }
    }
}
