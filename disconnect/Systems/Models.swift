import Foundation
import FirebaseFirestore

// MARK: - UserProfile Model
// ここで定義を一元管理します
struct UserProfile: Codable, Identifiable, Hashable {
    @DocumentID var id: String?
    let display_name: String
    let created_at: Timestamp
    let email: String
    let icon_url: String
    
    // オプショナル項目
    let age: Int?
    let country: String?
    
    // タイマー関連
    let startTime: Timestamp?
    let lastUpdated: Timestamp?
    let TuneTime: Timestamp?
    
    // 統計関連
    let longest: TimeInterval?
    let sum_all: TimeInterval?
    let sum_week: TimeInterval?
    
    // その他
    let fcmToken: String?
    let friends: [String]?
    let bio: String?
}

// MARK: - Post Model
// HomeViewなどで使用するPostモデルもここに定義します
struct Post: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    
    var body: String
    var like: Int
    var userID: String
    var postDate: Timestamp
    
    // UserProfile型のauthorを持つようにします
    var author: UserProfile?

    enum CodingKeys: String, CodingKey {
        case id
        case body
        case like
        case userID
        case postDate = "Posts" // Firestoreのフィールド名に合わせる
        // authorは除外
    }
    
    static func == (lhs: Post, rhs: Post) -> Bool {
        return lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
