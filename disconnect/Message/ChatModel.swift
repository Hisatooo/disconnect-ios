import Foundation
import FirebaseFirestore
import FirebaseAuth

// MARK: - Models

struct Message: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    let senderId: String
    let text: String
    let timestamp: Timestamp
    let type: String
    let readBy: [String]
}

// プレビューで表示するためのサンプルMessageデータ
fileprivate let mockMessagesForPreview: [Message] = [
    .init(id: "1", senderId: "opponentUser", text: "こんにちは！お元気ですか？", timestamp: .init(date: Date().addingTimeInterval(-3600)), type: "text", readBy: []),
    .init(id: "2", senderId: "currentUser", text: "はい、元気です！そちらはどうですか？", timestamp: .init(date: Date().addingTimeInterval(-3540)), type: "text", readBy: []),
    .init(id: "3", senderId: "opponentUser", text: "こちらも元気です。このUI、いい感じですね！", timestamp: .init(date: Date().addingTimeInterval(-3480)), type: "text", readBy: []),
    .init(id: "4", senderId: "currentUser", text: "ありがとうございます！改行もキーボードもいい感じに動作するようになりました。", timestamp: .init(date: Date().addingTimeInterval(-3420)), type: "text", readBy: [])
]


// MARK: - ViewModel

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages = [Message]()
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    private let chatroomId: String

    init(chatroomId: String) {
        self.chatroomId = chatroomId
        
        // --- ★ 修正点: プレビューかどうかを判定 ---
        // 実行環境がXcodeのプレビューかどうかを判定
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            // プレビューの場合、モックデータを取得
            fetchMockMessages()
        } else {
            // 通常の実行（シミュレータや実機）の場合、Firebaseからデータを取得
            print("DEBUG (ChatView): 1. ViewModelがチャットルームID [\(chatroomId)] で初期化されました。")
            fetchMessages()
        }
    }
    
    deinit {
        listener?.remove()
        print("DEBUG (ChatView): ViewModel for chatroom \(chatroomId) deinitialized.")
    }
    
    // --- プレビュー専用のデータ取得メソッド ---
    private func fetchMockMessages() {
        print("DEBUG (ChatView): プレビューモードで実行中です。モックデータを取得します。")
        self.messages = mockMessagesForPreview
    }

    func fetchMessages() {
        // --- DEBUG 2 ---
        print("DEBUG (ChatView): 2. fetchMessages()が呼び出され、メッセージの取得を開始します。")
        
        let query = db.collection("chatroom").document(chatroomId)
                          .collection("messages")
                          .order(by: "timestamp", descending: false)

        listener = query.addSnapshotListener { snapshot, error in
            if let error = error {
                // --- DEBUG 3 (Error) ---
                print("DEBUG (ChatView): 3. メッセージ取得でエラーが発生しました: \(error.localizedDescription)")
                return
            }
            
            guard let documents = snapshot?.documents else {
                print("DEBUG (ChatView): 3. メッセージのドキュメントが見つかりませんでした。")
                return
            }
            
            // --- DEBUG 3 (Success) ---
            print("DEBUG (ChatView): 3. Firestoreが \(documents.count) 件のメッセージを返しました。")
            
            self.messages = documents.compactMap { document -> Message? in
                do {
                    return try document.data(as: Message.self)
                } catch {
                    // --- DEBUG 4 (Error) ---
                    print("DEBUG (ChatView): 4. ドキュメント [\(document.documentID)] のマッピングに失敗しました: \(error)")
                    return nil
                }
            }
            // --- DEBUG 4 (Success) ---
            print("DEBUG (ChatView): 4. ViewModelのmessages配列が更新され、\(self.messages.count) 件のメッセージが格納されました。")
        }
    }

    func sendMessage(text: String) async {
        guard let currentUserId = Auth.auth().currentUser?.uid else {
            print("Error: User not logged in.")
            return
        }
        let trimmedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        
        let newMessage = Message(
            senderId: currentUserId,
            text: trimmedText,
            timestamp: Timestamp(date: Date()),
            type: "text",
            readBy: [currentUserId]
        )
        
        do {
            try db.collection("chatroom").document(chatroomId).collection("messages").addDocument(from: newMessage)
            try await updateLastMessage(text: trimmedText)
            print("DEBUG (ChatView): メッセージ送信成功")
        } catch {
            print("DEBUG (ChatView): メッセージ送信失敗: \(error.localizedDescription)")
        }
    }
    
    private func updateLastMessage(text: String) async throws {
        let chatroomRef = db.collection("chatroom").document(chatroomId)
        let lastMessageData: [String: Any] = [
            "text": text,
            "timestamp": Timestamp(date: Date())
        ]
        try await chatroomRef.updateData(["lastMessage": lastMessageData])
    }
}
