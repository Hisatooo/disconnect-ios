import Foundation

// 通知の種類を定義するEnum
enum NotificationType {
    case message(user: User, message: String)
    case follow(user: User, isFollowed: Bool)
    case system(title: String, message: String)
    case like(user: User, postPreview: String)
    case comment(user: User, comment: String)
}

// 通知リストに表示するためのアイテム
struct NotificationItem: Identifiable {
    let id = UUID()
    let timestamp: Date
    let type: NotificationType
}

// --- プレビュー用のダミーデータ ---
// Models.swiftのUserモデルを使うように修正
struct DummyData {
    // profileImageURLにSFSymbolの名前を文字列として渡す
    static let user1 = User(id: "user001", userName: "Taro", profileImageURL: "person.fill")
    static let user2 = User(id: "user002", userName: "Hanako", profileImageURL: "person.crop.circle.fill")
    static let user3 = User(id: "user003", userName: "Kenji", profileImageURL: "person.2.fill")

    static let notifications: [NotificationItem] = [
        .init(timestamp: Date(), type: .message(user: user1, message: "こんにちは！元気ですか？次のプロジェクトの件で少し話したいことがあります。")),
        .init(timestamp: Date().addingTimeInterval(-3600), type: .follow(user: user2, isFollowed: false)),
        .init(timestamp: Date().addingTimeInterval(-7200), type: .system(title: "メンテナンスのお知らせ", message: "本日25:00より1時間、サーバーメンテナンスを実施します。")),
        .init(timestamp: Date().addingTimeInterval(-10800), type: .like(user: user3, postPreview: "SwiftUIの新しい機能について")),
        .init(timestamp: Date().addingTimeInterval(-21600), type: .comment(user: user1, comment: "とても参考になりました！")),
        .init(timestamp: Date().addingTimeInterval(-43200), type: .follow(user: user3, isFollowed: true)),
    ]
}
