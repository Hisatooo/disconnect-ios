// ChatModel.swift（デバッグメッセージ付き修正版）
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

// MARK: - ViewModel

@MainActor
class ChatViewModel: ObservableObject {
    @Published var messages = [Message]()
    
    private let db = Firestore.firestore()
    private var listener: ListenerRegistration?
    private let chatroomId: String

    init(chatroomId: String) {
        self.chatroomId = chatroomId
        // --- DEBUG 1 ---
        print("DEBUG (ChatView): 1. ViewModelがチャットルームID [\(chatroomId)] で初期化されました。")
        fetchMessages()
    }
    
    deinit {
        listener?.remove()
        print("DEBUG (ChatView): ViewModel for chatroom \(chatroomId) deinitialized.")
    }

    func fetchMessages() {
        // --- DEBUG 2 ---
        print("DEBUG (ChatView): 2. fetchMessages()が呼び出され、メッセージの取得を開始します。")
        
        // 注意：サブコレクション名が "message" ではなく "messages" の場合はここを修正してください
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
