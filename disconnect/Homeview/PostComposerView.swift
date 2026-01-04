//
//  PostComposerView.swift
//  disconnect
//
//  Created by uk on 2025/12/11.
//

import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

// MARK: - 新規投稿画面
struct PostComposerView: View {
    @Environment(\.dismiss) var dismiss
    @State private var postText = ""
    @State private var isPosting = false
    @State private var lastTuneTime: String = "" // 取得した時間を保持するState
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 40)).foregroundColor(.gray)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            TextEditor(text: $postText)
                                .frame(minHeight: 120)
                                .scrollContentBackground(.hidden)
                                .background(Color.clear).foregroundColor(.white)
                                .focused($isTextFieldFocused)
                                .placeholder(when: postText.isEmpty) {
                                    Text("いま何してる？").foregroundColor(.gray).padding(.top, 8).padding(.leading, 4)
                                }
                            
                            // MARK: - UI改善: 集中時間の表示と文字数カウント
                            HStack {
                                // 取得した集中時間がある場合のみ表示
                                if !lastTuneTime.isEmpty {
                                    HStack(spacing: 4) {
                                        Image(systemName: "hourglass")
                                        Text("集中時間: \(formatTime(lastTuneTime))") // hhmmを整形して表示
                                    }
                                    .font(.caption)
                                    .foregroundColor(.orange)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.orange.opacity(0.15))
                                    .cornerRadius(8)
                                }
                                
                                Spacer()
                                
                                Text("\(postText.count)/280")
                                    .font(.caption).foregroundColor(postText.count > 280 ? .red : .gray)
                            }
                        }
                    }
                    .padding()
                    Spacer()
                    
                    // ツールバー
                    HStack(spacing: 20) {
                        Button(action: {}) { Image(systemName: "photo").foregroundColor(.blue).font(.title2) }
                        Button(action: {}) { Image(systemName: "gift").foregroundColor(.blue).font(.title2) }
                        Button(action: {}) { Image(systemName: "location").foregroundColor(.blue).font(.title2) }
                        Spacer()
                    }
                    .padding().background(Color.gray.opacity(0.1))
                }
            }
            .navigationTitle("新規投稿")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("キャンセル") { dismiss() }.foregroundColor(.white) }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { Task { await postNewPost() } }) {
                        if isPosting {
                            ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("投稿")
                                .fontWeight(.bold)
                                .foregroundColor(canPost ? .white : .gray)
                                .padding(.horizontal, 16).padding(.vertical, 8)
                                .background(canPost ? Color.blue : Color.gray.opacity(0.3)).cornerRadius(20)
                        }
                    }
                    .disabled(!canPost || isPosting)
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onAppear { isTextFieldFocused = true }
            // MARK: - 画面表示時に前回のロック時間を取得
            .task {
                await fetchLastTuneTime()
            }
        }
    }
    
    private var canPost: Bool { !postText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && postText.count <= 280 }
    
    // MARK: - 時間表示の整形用ヘルパー (例: "0130" -> "01:30")
    private func formatTime(_ time: String) -> String {
        guard time.count == 4 else { return time }
        let prefix = time.prefix(2)
        let suffix = time.suffix(2)
        return "\(prefix):\(suffix)"
    }
    
    // MARK: - ユーザーデータの取得処理
    private func fetchLastTuneTime() async {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        do {
            let db = Firestore.firestore()
            let document = try await db.collection("users").document(userID).getDocument()
            
            if let data = document.data(),
               let time = data["last_tunetime"] as? String {
                await MainActor.run {
                    self.lastTuneTime = time
                }
            }
        } catch {
            print("🚨 DEBUG: ユーザーデータ取得エラー: \(error.localizedDescription)")
        }
    }
    
    private func postNewPost() async {
        guard let userID = Auth.auth().currentUser?.uid else { return }
        isPosting = true
        do {
            let db = Firestore.firestore()
            
            // MARK: - Postデータの作成 (timeフィールドを追加)
            let postData: [String: Any] = [
                "userID": userID,
                "body": postText.trimmingCharacters(in: .whitespacesAndNewlines),
                "Posts": Timestamp(date: Date()),
                "like": 0,
                "commentCount": 0,
                "time": lastTuneTime // 取得した hhmm 文字列をそのまま保存
            ]
            
            try await db.collection("posts").addDocument(data: postData)
            dismiss()
        } catch {
            print("🚨 DEBUG: 投稿エラー: \(error.localizedDescription)")
            isPosting = false
        }
    }
}

// MARK: - 返信作成画面
struct ReplyComposerView: View {
    let originalPost: Post
    @Environment(\.dismiss) var dismiss
    @State private var replyText = ""
    @State private var isPosting = false
    @FocusState private var isTextFieldFocused: Bool
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .top, spacing: 12) {
                            VStack {
                                Image(systemName: "person.circle.fill").font(.system(size: 40)).foregroundColor(.gray)
                                Rectangle().fill(Color.gray.opacity(0.3)).frame(width: 2).frame(maxHeight: .infinity)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 4) {
                                    Text(originalPost.author?.display_name ?? "読み込み中...").fontWeight(.bold).foregroundColor(.white)
                                    Text("・\(originalPost.postDate.dateValue(), style: .relative)").font(.subheadline).foregroundColor(.gray)
                                }
                                Text(originalPost.body).foregroundColor(.white).font(.body).padding(.vertical, 4)
                                Text("\(originalPost.author?.display_name ?? "")への返信").font(.subheadline).foregroundColor(.gray).padding(.top, 4)
                            }
                        }
                        .padding(.horizontal).padding(.top)
                        
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "person.circle.fill").font(.system(size: 40)).foregroundColor(.gray)
                            VStack(alignment: .leading, spacing: 8) {
                                TextEditor(text: $replyText)
                                    .frame(minHeight: 120)
                                    .scrollContentBackground(.hidden)
                                    .background(Color.clear).foregroundColor(.white)
                                    .focused($isTextFieldFocused)
                                    .placeholder(when: replyText.isEmpty) {
                                        Text("返信を投稿").foregroundColor(.gray).padding(.top, 8).padding(.leading, 4)
                                    }
                                HStack { Spacer(); Text("\(replyText.count)/280").font(.caption).foregroundColor(replyText.count > 280 ? .red : .gray) }
                            }
                        }
                        .padding(.horizontal)
                        Spacer(minLength: 100)
                    }
                }
                VStack {
                    Spacer()
                    HStack(spacing: 20) {
                        Button(action: {}) { Image(systemName: "photo").foregroundColor(.blue).font(.title2) }
                        Button(action: {}) { Image(systemName: "gift").foregroundColor(.blue).font(.title2) }
                        Button(action: {}) { Image(systemName: "location").foregroundColor(.blue).font(.title2) }
                        Spacer()
                    }
                    .padding().background(Color.gray.opacity(0.1))
                }
            }
            .navigationTitle("返信")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("キャンセル") { dismiss() }.foregroundColor(.white) }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { Task { await postReply() } }) {
                        if isPosting { ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white)) }
                        else {
                            Text("返信").fontWeight(.bold).foregroundColor(canPost ? .white : .gray)
                                .padding(.horizontal, 16).padding(.vertical, 8)
                                .background(canPost ? Color.blue : Color.gray.opacity(0.3)).cornerRadius(20)
                        }
                    }
                    .disabled(!canPost || isPosting)
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
            .onAppear { isTextFieldFocused = true }
        }
    }
    
    private var canPost: Bool { !replyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && replyText.count <= 280 }
    
    private func postReply() async {
        guard let postID = originalPost.id, let userID = Auth.auth().currentUser?.uid else { return }
        isPosting = true
        do {
            let db = Firestore.firestore()
            let commentData: [String: Any] = [
                "postID": postID, "userID": userID,
                "body": replyText.trimmingCharacters(in: .whitespacesAndNewlines), "commentDate": Timestamp(date: Date())
            ]
            try await db.collection("comments").addDocument(data: commentData)
            try await db.collection("posts").document(postID).updateData(["commentCount": FieldValue.increment(Int64(1))])
            dismiss()
        } catch { print("🚨 DEBUG: 返信投稿エラー: \(error.localizedDescription)"); isPosting = false }
    }
}

// MARK: - プレースホルダー拡張
// これがないと .placeholder(...) でエラーになります
extension View {
    func placeholder<Content: View>(when shouldShow: Bool, alignment: Alignment = .leading, @ViewBuilder placeholder: () -> Content) -> some View {
        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
}

#Preview{
    PostComposerView()
}
