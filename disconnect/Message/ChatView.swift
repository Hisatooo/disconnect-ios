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
            // --- 修正点 1: キーボードを閉じるためのタップジェスチャーを追加 ---
            .onTapGesture {
                hideKeyboard()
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
//メッセージの形変えるとこ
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
                .background(isFromCurrentUser ? Color(.systemBrown) : Color(.systemGray5))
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

struct MessageInputView: View {
    @Binding var messageText: String
    let onSend: () -> Void
    
    var body: some View {
        // TextEditorの高さに合わせて送信ボタンの垂直位置を調整するため .bottom を指定
        HStack(alignment: .bottom, spacing: 12) {
            // TextEditorをZStackで囲み、プレースホルダーを擬似的に実装
            ZStack(alignment: .topLeading) {
                // TextEditorにはplaceholderがないため、テキストが空の場合に表示する
                if messageText.isEmpty {
                    Text("Message...")
                        .foregroundColor(Color(.placeholderText))
                        .padding(.horizontal, 4) // TextEditorの内部paddingと合わせる
                        .padding(.vertical, 8)
                }
                
                // 複数行入力可能なTextEditorを使用
                TextEditor(text: $messageText)
                    // 背景を透明にしてZStackの背景色が見えるようにする
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    // 入力テキストの量に応じて高さを可変にする (最小36pt, 最大150pt)
                    .frame(minHeight: 36, maxHeight: 45)
            }
            .padding(.horizontal, 12)
            .background(Color(.systemGray6))
            .cornerRadius(20)
            
            Button(action: onSend) {
                Image(systemName: "arrow.up.circle.fill")
                    .resizable()
                    .frame(width: 32, height: 32)
                    .foregroundColor(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .gray : .blue)
            }
            .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding()
        .background(.thinMaterial)
    }
}


// --- 修正点 3: キーボード操作のためのヘルパーを追加 ---
extension View {
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

#Preview {
    // NavigationViewでラップすると、実際の画面のようにナビゲーションバーが表示される
    NavigationView {
        // 1. プレビューで使うためのChatオブジェクトを生成
        // Note: Chat と LastMessage の定義は ChatListView.swift にある想定です
        let mockChat = Chat(
            id: "mockChatID",
            joined: ["currentUser", "opponentUser"],
            lastMessage: .init(
                text: "こちらこそ！",
                timestamp: .init(date: Date())
            )
        )
        
        // 2. ChatViewにモックオブジェクトを渡して初期化
        ChatView(chat: mockChat)
            // プレビューでEnvironmentObjectが必要な場合はここで設定
            .environmentObject(UIStateModel())
    }
}

