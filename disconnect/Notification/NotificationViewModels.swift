import Foundation
import FirebaseFirestore
import FirebaseAuth

// MARK: - Notification Types
enum NotificationType {
    case message(user: UserProfile, message: String)
    case friendRequest(user: UserProfile)
    case system(title: String, message: String)
    case like(user: UserProfile, postTitle: String)
    case reply(user: UserProfile, comment: String)
    case unknown
}

// データモデル
struct NotificationItem: Identifiable {
    let id: String
    let timestamp: Date
    let type: NotificationType
    let withSound: Bool
    let isRead: Bool?
    
    // ★追加: 遷移先IDを保持するフィールド
    let contentID: String?
}

// MARK: - ViewModel
class NotificationViewModel: ObservableObject {
    @Published var notifications: [NotificationItem] = []
    private var db = Firestore.firestore()
    private var listener: ListenerRegistration?
    
    init() {
        startListening()
    }
    
    deinit {
        listener?.remove()
    }
    
    // ▼ Firestoreの監視を開始
    func startListening() {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return }
        
        listener = db.collection("users")
            .document(currentUserId)
            .collection("notifications")
            .order(by: "time", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let documents = snapshot?.documents else {
                    if let error = error {
                        print("Error fetching notifications: \(error.localizedDescription)")
                    }
                    return
                }
                
                self?.notifications = documents.compactMap { doc in
                    self?.mapDocumentToNotificationItem(doc)
                }
            }
    }
    
    // ▼ スワイプ削除機能
    func deleteNotification(at offsets: IndexSet) {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return }
        
        offsets.forEach { index in
            let notification = notifications[index]
            
            db.collection("users")
                .document(currentUserId)
                .collection("notifications")
                .document(notification.id)
                .delete { error in
                    if let error = error {
                        print("Error removing document: \(error)")
                    }
                }
        }
        notifications.remove(atOffsets: offsets)
    }
    
    // ▼ データを変換
    private func mapDocumentToNotificationItem(_ doc: QueryDocumentSnapshot) -> NotificationItem? {
        let data = doc.data()
        let docId = doc.documentID
        
        guard let timestamp = (data["time"] as? Timestamp)?.dateValue(),
              let typeString = data["type"] as? String else { return nil }
        
        let abstract = data["abstract"] as? String ?? ""
        let mainText = data["main"] as? String ?? ""
        let withSound = data["withsound"] as? Bool ?? false
        let isRead = data["isRead"] as? Bool
        
        // ★追加: contentIDの取得
        let contentID = data["contentID"] as? String
        
        let senderId = data["senderUid"] as? String
        let senderName = data["senderName"] as? String ?? "Unknown"
        let senderIcon = data["senderIcon"] as? String ?? ""
        
        let senderUser = UserProfile(
            id: senderId,
            display_name: senderName,
            created_at: Timestamp(),
            email: "",
            icon_url: senderIcon,
            age: nil, startTime: nil, lastUpdated: nil, TuneTime: nil,last_tunetime: nil,longest: nil, sum_all: nil, sum_week: nil, fcmToken: nil, friends: nil, bio: nil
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
            // unknownタイプも表示する場合はここで設定
            return nil
        }
        
        return NotificationItem(
            id: docId,
            timestamp: timestamp,
            type: notificationType,
            withSound: withSound,
            isRead: isRead,
            contentID: contentID // ★ここでモデルにセット
        )
    }
}
