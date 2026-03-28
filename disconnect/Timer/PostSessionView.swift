import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

struct PostSessionView: View {
    let duration: TimeInterval
    let completed: Bool
    let onDismiss: () -> Void

    @State private var taskText = ""
    @State private var commentText = ""
    @State private var isPosting = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    // アイコン＋タイトル
                    VStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(completed ? Color.white.opacity(0.1) : Color.red.opacity(0.15))
                                .frame(width: 72, height: 72)
                            Image(systemName: completed ? "checkmark.circle" : "clock")
                                .font(.system(size: 32))
                                .foregroundColor(completed ? .white : .red)
                        }
                        Text(completed ? "デトックス完了！" : "セッション中断")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                        Text(formatDuration(duration))
                            .font(.system(size: 52, weight: .black))
                            .foregroundColor(.white)
                    }
                    .padding(.top, 48)

                    // 入力フィールド
                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("達成したこと（任意）")
                                .font(.caption).fontWeight(.bold)
                                .foregroundColor(.gray)
                            ZStack(alignment: .topLeading) {
                                if taskText.isEmpty {
                                    Text("例: 読書3章、英単語100個...")
                                        .foregroundColor(.gray.opacity(0.4))
                                        .padding(.top, 8).padding(.leading, 4)
                                        .allowsHitTesting(false)
                                }
                                TextEditor(text: $taskText)
                                    .frame(height: 80)
                                    .scrollContentBackground(.hidden)
                                    .foregroundColor(.white)
                            }
                            .padding(10)
                            .background(Color.white.opacity(0.06))
                            .cornerRadius(12)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text("一言コメント（任意）")
                                .font(.caption).fontWeight(.bold)
                                .foregroundColor(.gray)
                            TextField("今日のデトックスはどうでしたか？", text: $commentText)
                                .padding(12)
                                .background(Color.white.opacity(0.06))
                                .cornerRadius(12)
                                .foregroundColor(.white)
                        }
                    }
                    .padding(.horizontal, 20)

                    // ボタン
                    VStack(spacing: 12) {
                        Button(action: postAndDismiss) {
                            HStack {
                                if isPosting {
                                    ProgressView().tint(.black)
                                } else {
                                    Text("投稿する")
                                        .font(.body).fontWeight(.bold)
                                        .foregroundColor(.black)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.white)
                            .clipShape(Capsule())
                        }
                        .disabled(isPosting)

                        Button(action: onDismiss) {
                            Text("スキップ")
                                .font(.subheadline).fontWeight(.semibold)
                                .foregroundColor(.gray)
                                .padding(.vertical, 8)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 48)
                }
            }
        }
    }

    private func postAndDismiss() {
        guard let uid = Auth.auth().currentUser?.uid else { onDismiss(); return }
        isPosting = true
        let parts = [commentText, taskText].filter { !$0.isEmpty }
        let body = parts.isEmpty ? "デトックス完了 💪" : parts.joined(separator: "\n")
        let timeStr = formatDuration(duration)
        Task {
            do {
                let db = Firestore.firestore()
                let userDoc = try await db.collection("users").document(uid).getDocument()
                let userData = userDoc.data()
                let postData: [String: Any] = [
                    "userID": uid,
                    "body": body,
                    "time": timeStr,
                    "like": 0,
                    "postDate": Timestamp(date: Date()),
                    "isPublic": true,
                    "display_name": userData?["display_name"] as? String ?? "",
                    "icon_url": userData?["icon_url"] as? String ?? "",
                ]
                try await db.collection("posts").addDocument(data: postData)
            } catch {
                print("Post error: \(error)")
            }
            await MainActor.run {
                isPosting = false
                onDismiss()
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let h = Int(seconds) / 3600
        let m = (Int(seconds) % 3600) / 60
        let s = Int(seconds) % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%d:%02d", m, s)
    }
}
