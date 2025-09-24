import Foundation
import FirebaseFirestore // Timestampのために必要

// Firestoreの"users"コレクションのドキュメントに対応するモデル
struct User: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var userName: String
    var profileImageURL: String? // プロフィール画像のURLなどを想定
}

// Firestoreの"posts"コレクションのドキュメントに対応するモデル
struct Post: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var text: String
    var userID: String
    var Posts: Timestamp
    
    // Firestoreからデコードされた後、ViewModelでユーザー情報を格納するためのプロパティ
    // Codableの対象から外す
    var author: User?
    
    enum CodingKeys: String, CodingKey {
        case id
        case text
        case userID
        case Posts
        // 'author'は含めない
    }
}
