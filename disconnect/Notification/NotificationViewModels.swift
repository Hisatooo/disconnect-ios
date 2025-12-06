import Foundation
import FirebaseFirestore
import FirebaseAuth

// MARK: - Notification Types
enum NotificationType {
    case message(user: UserProfile, message: String)        // ①メッセージ
    case friendRequest(user: UserProfile)                   // ②フレンド申請
    case system(title: String, message: String)             // ③運営メッセージ
    case like(user: UserProfile, postTitle: String)         // ④いいね
    case reply(user: UserProfile, comment: String)          // ⑤リプライ
    case unknown
}

// データモデル
struct NotificationItem: Identifiable {
    let id: String
    let timestamp: Date
    let type: NotificationType
    let withSound: Bool
    let isRead: Bool?
}

// MARK: - ViewModel
class NotificationViewModel: ObservableObject {
    @Published var notifications: [NotificationItem] = []
    private var db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    init() {
        print("DEBUG: NotificationViewModel initialized")
        startListening()
    }
    
    deinit {
        print("DEBUG: NotificationViewModel deinitialized")
        listener?.remove()
    }
    
    // ▼ Firestoreの監視を開始
    func startListening() {
        print("DEBUG: startListening() called")
        
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            print("DEBUG: ⚠️ No current user logged in. Cannot fetch notifications.")
            return
        }
        
        print("DEBUG: currentUserId: \(currentUserId)")
        print("DEBUG: Listening to path: users/\(currentUserId)/notifications")
        
        // パス: users/[currentUserId]/notifications
        listener = db.collection("users")
            .document(currentUserId)
            .collection("notifications")
            .order(by: "time", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                if let error = error {
                    print("DEBUG: 🚨 Error fetching snapshots: \(error.localizedDescription)")
                    // 権限エラーの場合、ここに 'Missing or insufficient permissions' が出ます
                    return
                }
                
                guard let documents = snapshot?.documents else {
                    print("DEBUG: Snapshot is empty or nil")
                    self?.notifications = []
                    return
                }
                
                print("DEBUG: Snapshot received. Document count: \(documents.count)")
                
                self?.notifications = documents.compactMap { doc in
                    self?.mapDocumentToNotificationItem(doc)
                }
                
                print("DEBUG: Final notifications count after mapping: \(self?.notifications.count ?? 0)")
            }
    }
    
    // ▼ スワイプ削除機能
    func deleteNotification(at offsets: IndexSet) {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return }
        
        offsets.forEach { index in
            let notification = notifications[index]
            print("DEBUG: Attempting to delete notification ID: \(notification.id)")
            
            db.collection("users")
                .document(currentUserId)
                .collection("notifications")
                .document(notification.id)
                .delete { error in
                    if let error = error {
                        print("DEBUG: 🚨 Error removing document: \(error)")
                    } else {
                        print("DEBUG: Document successfully removed!")
                    }
                }
        }
        notifications.remove(atOffsets: offsets)
    }
    
    // ▼ データを変換
    private func mapDocumentToNotificationItem(_ doc: QueryDocumentSnapshot) -> NotificationItem? {
        let data = doc.data()
        let docId = doc.documentID
        
        // 詳細なデータ確認が必要な場合は以下のコメントを外してください
        // print("DEBUG: Mapping document ID: \(docId), Data: \(data)")
        
        // 必須項目のチェック
        guard let timestamp = (data["time"] as? Timestamp)?.dateValue() else {
            print("DEBUG: ⚠️ Document \(docId) skipped. Missing or invalid 'time' field.")
            return nil
        }
        
        guard let typeString = data["type"] as? String else {
            print("DEBUG: ⚠️ Document \(docId) skipped. Missing or invalid 'type' field.")
            return nil
        }
        
        // オプショナル項目
        let abstract = data["abstract"] as? String ?? ""
        let mainText = data["main"] as? String ?? ""
        let withSound = data["withsound"] as? Bool ?? false
        let isRead = data["isRead"] as? Bool
        
        // 送信者情報の取得
        let senderId = data["senderUid"] as? String
        let senderName = data["senderName"] as? String ?? "Unknown"
        let senderIcon = data["senderIcon"] as? String ?? ""
        
        // UserProfile作成 (ダミーデータも含む)
        let senderUser = UserProfile(
            id: senderId,
            display_name: senderName,
            created_at: Timestamp(),
            email: "",
            icon_url: senderIcon,
            age: nil, country: nil, startTime: nil, lastUpdated: nil, TuneTime: nil, longest: nil, sum_all: nil, sum_week: nil, fcmToken: nil, friends: nil, bio: nil
        )
        
        let notificationType: NotificationType
        
        switch typeString {
        case "message":
            notificationType = .message(user: senderUser, message: mainText)
        case "friend_request":
            notificationType = .friendRequest(user: senderUser)
        case "system":
            notificationType = .system(title: abstract, message: mainText)
        case "like":
            notificationType = .like(user: senderUser, postTitle: abstract)
        case "reply":
            notificationType = .reply(user: senderUser, comment: mainText)
        default:
            print("DEBUG: ⚠️ Document \(docId) skipped. Unknown type string: '\(typeString)'")
            return nil
        }
        
        return NotificationItem(
            id: docId,
            timestamp: timestamp,
            type: notificationType,
            withSound: withSound,
            isRead: isRead
        )
    }
}
