// UserProfile.swift に適用する修正
import Foundation
import FirebaseFirestore
// import FirebaseAuth (このファイルでは不要なら消してもOK)

// Firestoreのデータをマッピングするための構造体
struct UserProfile: Codable, Identifiable { // ◀︎ Identifiable を追加
    
    @DocumentID var id: String? // ◀︎ Identifiable準拠とID取得のため追加
    
    let display_name: String
    let created_at: Timestamp
    let email: String
    let icon_url: String
    let age: Int
    let country: String
    
    
    // --- タイマー関連 (オプショナル型) ---
    let startTime: Timestamp? //こいつタイマー終了後に消えるやつ
    let lastUpdated: Timestamp?
    let TuneTime:Timestamp?
    
    // --- 統計関連 (オプショナル型) ---
    let longest: TimeInterval?
    let sum_all: TimeInterval?
    let sum_week: TimeInterval?
    
    // --- その他 (オプショナル型) ---
    let fcmToken: String?
    let friends: [String]?
    let bio:String?
}
