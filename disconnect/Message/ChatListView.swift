// ChatListView.swift (修正版)
import SwiftUI
import FirebaseAuth
import FirebaseFirestore

// MARK: - Model for Chat List

// チャット一覧表示用のデータ構造
struct Chat: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    let joined: [String]
    let lastMessage: LastMessage? // lastMessageはテキストと時刻を持つオブジェクトに変更
}

// lastMessageフィールドの内部構造
struct LastMessage: Codable, Hashable {
    let text: String
    let timestamp: Timestamp
}


// MARK: - ViewModel for Chat List

@MainActor
class ChatListViewModel: ObservableObject {
    @Published var chats = [Chat]()
    private var listener: ListenerRegistration?
    
    init() {
        fetchChats()
    }
    
    deinit {
        listener?.remove()
    }
    
    func fetchChats() {
        guard let currentUserId = Auth.auth().currentUser?.uid else { return }
        
        listener = Firestore.firestore().collection("chatroom")
            .whereField("joined", arrayContains: currentUserId)
            .order(by: "lastMessage.timestamp", descending: true) // 注意：並び替えのキーを"lastMessage.timestamp"に変更
            .addSnapshotListener { snapshot, error in
                guard let documents = snapshot?.documents else {
                    print("Error fetching chats: \(error?.localizedDescription ?? "unknown")")
                    return
                }
                
                self.chats = documents.compactMap {
                    try? $0.data(as: Chat.self)
                }
            }
    }
}


// MARK: - Views

struct ChatListView: View {
    // チャット一覧専用のViewModelを初期化
    @StateObject private var viewModel = ChatListViewModel()
    
    var body: some View {
        NavigationView {
            List(viewModel.chats) { chat in
                // ChatViewにはchatオブジェクトのみを渡す
                NavigationLink(destination: ChatView(chat: chat)) {
                    ChatListRow(chat: chat)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Messages")
        }
    }
}

struct ChatListRow: View {
    let chat: Chat
    
    private var currentUserId: String? {
        Auth.auth().currentUser?.uid
    }
    
    private var opponentId: String {
        chat.joined.first(where: { $0 != currentUserId }) ?? "Unknown User"
    }
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 56, height: 56)
                .clipShape(Circle())
                .foregroundColor(.gray)

            VStack(alignment: .leading, spacing: 4) {
                Text(opponentId)
                    .font(.headline)
                    .fontWeight(.bold)
                
                // lastMessageオブジェクト内のテキストを表示
                Text(chat.lastMessage?.text ?? "No messages yet")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
            }
            
            Spacer()
            
            VStack(alignment: .trailing) {
                // lastMessageオブジェクト内のタイムスタンプをDateに変換して表示
                if let timestamp = chat.lastMessage?.timestamp {
                    Text(timestamp.dateValue(), style: .time)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

#Preview{
    ChatListView()
}
