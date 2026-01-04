// MARK: - Helper Loaders
// ナビゲーションや通知からIDだけ渡された時に、Firestoreからデータを取得して画面を表示するための補助View

import SwiftUI
import FirebaseFirestore

/// IDからChat情報を取得してChatViewを表示する
struct ChatLoaderView: View {
    let chatId: String
    @State private var chat: Chat? // あなたのプロジェクトの Chat モデル
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if let chat = chat {
                // データが取れたら本物のChatViewを表示
                ChatView(chat: chat)
            } else if isLoading {
                ProgressView("チャットを読み込み中...")
                    .navigationBarTitleDisplayMode(.inline)
            } else {
                Text("チャットが見つかりません")
                    .foregroundColor(.gray)
            }
        }
        .onAppear {
            fetchChat()
        }
    }
    
    private func fetchChat() {
        // "chatroom"コレクションからIDで検索
        Firestore.firestore().collection("chatroom").document(chatId).getDocument { snapshot, error in
            isLoading = false
            if let document = snapshot, document.exists {
                do {
                    // FirestoreのデータをChatモデルに変換
                    self.chat = try document.data(as: Chat.self)
                } catch {
                    print("チャットデータの解析エラー: \(error)")
                }
            } else {
                print("エラー: \(error?.localizedDescription ?? "不明なエラー")")
            }
        }
    }
}

/// IDからUserProfileを取得してFriendsProfileViewを表示する
struct ProfileLoaderView: View {
    let userId: String
    @State private var user: UserProfile? // あなたのプロジェクトの UserProfile モデル
    @State private var isLoading = true
    
    var body: some View {
        Group {
            if let user = user {
                // データが取れたら本物のプロフィール画面を表示
                FriendsProfileView(user: user)
            } else if isLoading {
                ProgressView("プロフィールを読み込み中...")
                    .navigationBarTitleDisplayMode(.inline)
            } else {
                Text("ユーザーが見つかりません")
                    .foregroundColor(.gray)
            }
        }
        .onAppear {
            fetchUserProfile()
        }
    }
    
    private func fetchUserProfile() {
        // "users"コレクションからIDで検索
        Firestore.firestore().collection("users").document(userId).getDocument { snapshot, error in
            isLoading = false
            if let document = snapshot, document.exists {
                do {
                    // FirestoreのデータをUserProfileモデルに変換
                    self.user = try document.data(as: UserProfile.self)
                } catch {
                    print("ユーザーデータの解析エラー: \(error)")
                }
            } else {
                print("エラー: \(error?.localizedDescription ?? "不明なエラー")")
            }
        }
    }
}