import Foundation
import FirebaseFirestore

// Firestoreの"users"コレクションのドキュ-メントに対応するモデル
struct User: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var userName: String
    var profileImageURL: String?
}

// Firestoreの"posts"コレクションのドキュメントに対応するモデル
struct Post: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    
    // Firestoreのフィールド名に合わせてプロパティ名を変更
    var body: String
    var like: Int
    var userID: String
    
    // Swiftの命名規則に合わせてプロパティ名を変更 (P -> p)
    var postDate: Timestamp
    
    // ViewModelでユーザー情報を後から格納するためのプロパティ
    var author: User?

    // CodingKeysを使用して、Swiftのプロパティ名とFirestoreのフィールド名を対応付け
    enum CodingKeys: String, CodingKey {
        case id
        case body
        case like
        case userID
        case postDate = "Posts" // "Posts" というフィールド名を postDate プロパティに紐付ける
        // author はFirestoreとの間で直接エンコード/デコードしないので含めない
    }
    
    // Hashableへの準拠を明確にする
    // authorは後から代入される可変プロパティの可能性があるため、idのみで比較する
    static func == (lhs: Post, rhs: Post) -> Bool {
        return lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
