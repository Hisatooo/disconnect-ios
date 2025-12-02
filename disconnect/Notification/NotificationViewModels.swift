import SwiftUI
import FirebaseFirestore
import FirebaseAuth

// MARK: - Notification Types
enum NotificationType {
    case message(user: UserProfile, message: String) // User -> UserProfile
    case follow(user: UserProfile, isFollowed: Bool)
    case system(title: String, message: String)
    case like(user: UserProfile, postPreview: String)
    case comment(user: UserProfile, comment: String)
}

struct NotificationItem: Identifiable {
    let id: String
    let timestamp: Date
    let type: NotificationType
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
    
    func startListening() {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return }
        
        listener = db.collection("notifications")
            .whereField("recipientId", isEqualTo: currentUserId)
            .order(by: "timestamp", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let documents = snapshot?.documents else { return }
                self?.notifications = documents.compactMap { doc in
                    self?.mapDocumentToNotificationItem(doc)
                }
            }
    }
    
    private func mapDocumentToNotificationItem(_ doc: QueryDocumentSnapshot) -> NotificationItem? {
        let data = doc.data()
        let docId = doc.documentID
        
        guard let timestamp = (data["timestamp"] as? Timestamp)?.dateValue(),
              let typeString = data["type"] as? String else { return nil }
        
        let senderId = data["senderId"] as? String
        let senderName = data["senderName"] as? String ?? "Unknown"
        let senderIcon = data["senderImage"] as? String ?? ""
        
        // UserProfileの作成 (ダミー値で埋める)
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
            let msgBody = data["messageBody"] as? String ?? ""
            notificationType = .message(user: senderUser, message: msgBody)
        case "follow":
            let isFollowed = data["isFollowed"] as? Bool ?? false
            notificationType = .follow(user: senderUser, isFollowed: isFollowed)
        case "system":
            let title = data["title"] as? String ?? "お知らせ"
            let msg = data["systemMessage"] as? String ?? ""
            notificationType = .system(title: title, message: msg)
        case "like":
            let preview = data["postPreview"] as? String ?? ""
            notificationType = .like(user: senderUser, postPreview: preview)
        case "comment":
            let commentBody = data["commentBody"] as? String ?? ""
            notificationType = .comment(user: senderUser, comment: commentBody)
        default:
            return nil
        }
        
        return NotificationItem(id: docId, timestamp: timestamp, type: notificationType)
    }
}
