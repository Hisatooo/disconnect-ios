import FirebaseFirestore

// Firestoreのデータをマッピングするための構造体
//
// ▼▼▼ 修正点1: Identifiableプロトコルを追加 ▼▼▼
struct UserProfile: Identifiable, Codable {
    
    // ▼▼▼ 修正点2: @DocumentID を使ってidプロパティを追加 ▼▼▼
    // これで'Identifiable'のエラーが解決します。
    @DocumentID var id: String?
    
    // Swiftの命名規則（キャメルケース）に合わせてプロパティ名を変更します
    var displayName: String
    var createdAt: Timestamp
    var email: String
    var iconURL: String
    var age: Int? // データベースに存在しない可能性も考慮し、オプショナル型(?)にしておくと安全です
    var country: String? // 同上
    
    // ▼▼▼ 修正点3: FriendsViewで必要な `lastUpdated` プロパティを追加 ▼▼▼
    // これで'lastUpdated'が見つからないエラーが解決します。
    var lastUpdated: Timestamp?
    
    // Firestoreのフィールド名とSwiftのプロパティ名を対応付けるための設定
    enum CodingKeys: String, CodingKey {
        case id
        case displayName = "display_name"
        case createdAt = "created_at"
        case email
        case iconURL = "icon_url"
        case age, country, lastUpdated
    }
}
