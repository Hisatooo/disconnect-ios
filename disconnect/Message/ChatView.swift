import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct ChatView: View {
    // ChatListViewから渡されるChatオブジェクト
    let chat: Chat
    
    // このView専用のViewModel。chatroomIdを渡して初期化する
    @StateObject private var viewModel: ChatViewModel
    
    // ContentViewから共有されたUIの状態を管理するオブジェクト
    @EnvironmentObject private var uiState: UIStateModel
    
    @State private var messageText: String = ""
    
    private var currentUserId: String? {
        return Auth.auth().currentUser?.uid
    }
    
    private var opponentId: String {
        return chat.joined.first(where: { $0 != currentUserId }) ?? "Unknown User"
    }
    
    // ViewのinitでViewModelを初期化
    init(chat: Chat) {
        self.chat = chat
        // StateObjectをinit内で初期化するための定型句
        _viewModel = StateObject(wrappedValue: ChatViewModel(chatroomId: chat.id ?? ""))
    }

    var body: some View {
        VStack(spacing: 0) {
            // メッセージ表示エリア
            ScrollView {
                ScrollViewReader { scrollViewProxy in
                    VStack {
                        ForEach(viewModel.messages) { message in
                            MessageBubble(message: message, isFromCurrentUser: message.senderId == currentUserId)
                        }
                    }
                    .onChange(of: viewModel.messages.count) {
                        if let lastMessageId = viewModel.messages.last?.id {
                            withAnimation {
                                scrollViewProxy.scrollTo(lastMessageId, anchor: .bottom)
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top)
                }
            }
            
            // メッセージ入力エリア
            MessageInputView(messageText: $messageText, onSend: sendMessage)
        }
        .navigationTitle(opponentId)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // 画面が表示されたらタブバーを隠す
            uiState.isTabBarHidden = true
        }
        .onDisappear {
            // 画面が消えたらタブバーを再表示する
            uiState.isTabBarHidden = false
        }
    }
    
    private func sendMessage() {
        Task {
            await viewModel.sendMessage(text: messageText)
            messageText = ""
        }
    }
}

// MARK: - Subviews

// メッセージの吹き出しView
struct MessageBubble: View {
    let message: Message
    let isFromCurrentUser: Bool
    
    var body: some View {
        HStack {
            if isFromCurrentUser {
                Spacer()
            }
            
            Text(message.text)
                .padding(12)
                .background(isFromCurrentUser ? .blue : Color(.systemGray5))
                .foregroundColor(isFromCurrentUser ? .white : .primary)
                .cornerRadius(20)
                .frame(maxWidth: 300, alignment: isFromCurrentUser ? .trailing : .leading)

            if !isFromCurrentUser {
                Spacer()
            }
        }
        .padding(.vertical, 4)
    }
}

// メッセージ入力バー
struct MessageInputView: View {
    @Binding var messageText: String
    let onSend: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            TextField("Message...", text: $messageText)
                .padding(12)
                .background(Color(.systemGray6))
                .cornerRadius(20)
            
            Button(action: onSend) {
                Image(systemName: "arrow.up.circle.fill")
                    .resizable()
                    .frame(width: 32, height: 32)
                    .foregroundColor(messageText.isEmpty ? .gray : .blue)
            }
            .disabled(messageText.isEmpty)
        }
        .padding()
        .background(.thinMaterial)
    }
}
