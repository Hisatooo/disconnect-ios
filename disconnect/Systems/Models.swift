import Foundation
import FirebaseFirestore

// MARK: - UserProfile Model
struct UserProfile: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    let display_name: String
    let created_at: Timestamp
    let email: String
    let icon_url: String
    
    // オプショナル項目
    let age: Int?
    
    // タイマー関連
    let startTime: Timestamp?
    let lastUpdated: Timestamp?
    let TuneTime: Timestamp?
    
    // 前回時間は "HHmm" 形式の文字列 (例: "0130" = 1時間30分)
    let last_tunetime: String?
    
    // ▼▼▼ 修正: 統計関連を Int (分単位) に変更 ▼▼▼
    let longest: Int?
    let sum_all: Int?
    let sum_week: Int?
    // ▲▲▲▲▲▲
    
    // その他
    let fcmToken: String?
    let friends: [String]?
    let isPublic: Bool?
    var avatarConfig: AvatarConfig?
    let bio: String?
}

// MARK: - Post Model
struct Post: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    
    var body: String
    var like: Int
    var userID: String
    var postDate: Timestamp
    
    // Firestoreの time (String型 "0010"など)
    var time: String?
    
    var author: UserProfile?

    enum CodingKeys: String, CodingKey {
        case id
        case body
        case like
        case userID
        case postDate = "Posts"
        case time
    }
    
    // (以下のイニシャライザなどは変更なし、必要に応じて前回のカスタムデコードを使用)
    static func == (lhs: Post, rhs: Post) -> Bool {
        return lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Group Model
struct UserGroup: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var emoji: String
    var color: String
    var ownerUID: String
    var memberUIDs: [String]
    var maxMembers: Int
    var streak: Int
    var description: String
    var createdAt: Timestamp
}
