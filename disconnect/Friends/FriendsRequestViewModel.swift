//
//  FriendsRequestViewModel.swift
//  disconnect
//
//  Created by uk on 2025/12/16.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

// MARK: - ViewModel (リクエスト取得・承認・拒否ロジック)
@MainActor
class FriendsRequestViewModel: ObservableObject {
    @Published var requestingUsers: [UserProfile] = [] // 申請してきているユーザーのリスト
    @Published var isLoading = true
    
    private var db = Firestore.firestore()
    private var currentUid: String? { Auth.auth().currentUser?.uid }
    
    // MARK: - 申請一覧を取得
    func fetchFriendRequests() {
        guard let myUid = currentUid else { return }
        
        isLoading = true
        requestingUsers = []
        
        Task {
            do {
                // 1. 自分のドキュメントを取得
                let myDoc = try await db.collection("users").document(myUid).getDocument()
                
                // 2. 'friendsrequest' 配列 (Stringの配列) を取り出す
                // ▼▼▼ 修正: "friendRequests" -> "friendsrequest" ▼▼▼
                guard let requestIDs = myDoc.data()?["friendsrequest"] as? [String], !requestIDs.isEmpty else {
                    print("DEBUG: 届いているフレンド申請はありません (配列が空、または存在しません)。")
                    self.isLoading = false
                    return
                }
                
                // ▼▼▼ デバッグログ: 要素数の確認 ▼▼▼
                print("DEBUG: 取得したフレンド申請ID数: \(requestIDs.count)")
                print("DEBUG: 申請IDリスト詳細: \(requestIDs)")
                // ▲▲▲▲▲▲
                
                // 3. IDのリストから、それぞれの UserProfile を取得する
                var loadedUsers: [UserProfile] = []
                
                // (IDリストの数だけループして取得)
                for targetId in requestIDs {
                    let userDoc = try await db.collection("users").document(targetId).getDocument()
                    if let user = try? userDoc.data(as: UserProfile.self) {
                        loadedUsers.append(user)
                    }
                }
                
                // 4. UIに反映
                self.requestingUsers = loadedUsers
                self.isLoading = false
                print("DEBUG: プロフィール情報の取得完了。表示件数: \(self.requestingUsers.count)")
                
            } catch {
                print("DEBUG: リクエスト取得エラー: \(error.localizedDescription)")
                self.isLoading = false
            }
        }
    }
    
    // MARK: - 承認 (Accept)
    func acceptRequest(user: UserProfile) {
        guard let myUid = currentUid, let targetUid = user.id else { return }
        
        print("DEBUG: \(user.display_name) (ID: \(targetUid)) の申請を承認処理開始...")
        
        Task {
            do {
                // Batch処理の開始 (複数の書き込みを一括で行う)
                let batch = db.batch()
                
                let myRef = db.collection("users").document(myUid)
                let senderRef = db.collection("users").document(targetUid)
                
                // 1. 自分側の更新: リクエストから削除し、友達リストに追加
                batch.updateData([
                    // ▼▼▼ 修正: "friendrequests" -> "friendsrequest" ▼▼▼
                    "friendsrequest": FieldValue.arrayRemove([targetUid]),
                    "friends": FieldValue.arrayUnion([targetUid])
                ], forDocument: myRef)
                
                // 2. 相手側の更新: 友達リストに自分を追加 (相互フォローにする)
                batch.updateData([
                    "friends": FieldValue.arrayUnion([myUid])
                ], forDocument: senderRef)
                
                // コミット (実行)
                try await batch.commit()
                
                print("DEBUG: ✅ 承認処理完了。相互にfriendsに追加されました。")
                
                // UIから削除 (再取得せずともリストから消す)
                removeFromList(uid: targetUid)
                
            } catch {
                print("DEBUG: ❌ 承認エラー: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - 拒否 (Reject / Delete)
    func declineRequest(user: UserProfile) {
        guard let myUid = currentUid, let targetUid = user.id else { return }
        
        print("DEBUG: \(user.display_name) (ID: \(targetUid)) の申請を拒否処理開始...")
        
        Task {
            do {
                let myRef = db.collection("users").document(myUid)
                
                // 自分側の friendsrequest 配列から削除のみ行う
                // ▼▼▼ 修正: "friendrequests" -> "friendsrequest" ▼▼▼
                try await myRef.updateData([
                    "friendsrequest": FieldValue.arrayRemove([targetUid])
                ])
                
                print("DEBUG: ✅ 拒否処理完了。friendsrequestから削除されました。")
                
                // UIから削除
                removeFromList(uid: targetUid)
                
            } catch {
                print("DEBUG: ❌ 拒否エラー: \(error.localizedDescription)")
            }
        }
    }
    
    // UI用: 配列から該当ユーザーを除外するヘルパー
    private func removeFromList(uid: String) {
        withAnimation {
            self.requestingUsers.removeAll { $0.id == uid }
        }
    }
}
