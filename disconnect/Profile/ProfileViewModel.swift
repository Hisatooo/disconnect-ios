import Foundation
import FirebaseFirestore
import FirebaseAuth
import SwiftUI
import FirebaseMessaging // 【追加】FCM操作のために必要

@MainActor
class ProfileViewModel: ObservableObject {
    
    @Published var userProfile: UserProfile?
    @Published var errorMessage: String?
    
    // アラート表示用フラグ
    @Published var showErrorAlert: Bool = false
    
    // プロフィール編集画面用
    @Published var isLoading: Bool = false
    @Published var successMessage: String?
    
    private let db = Firestore.firestore()
    
    // MARK: - プロフィール取得 (Async/Await対応)
    func fetchUserProfile() {
        guard let uid = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ユーザーが見つかりません。"
            self.showErrorAlert = true
            return
        }
        
        // リセット
        self.errorMessage = nil
        self.showErrorAlert = false
        
        // Taskで非同期処理を開始 (@MainActor内なので自動的にメインスレッドで開始)
        Task {
            do {
                let userRef = db.collection("users").document(uid)
                
                // コールバックではなく await を使用して待機
                let document = try await userRef.getDocument()
                
                // デコード処理
                let profile = try document.data(as: UserProfile.self)
                self.userProfile = profile
                
            } catch {
                // エラー処理
                self.errorMessage = "プロフィールの取得に失敗しました: \(error.localizedDescription)"
                self.showErrorAlert = true
                
                // Firestoreのデコードエラーなどの詳細用ログ
                print("DEBUG: Fetch Error: \(error)")
            }
        }
    }
    
    // MARK: - プロフィール更新 (Async/Await対応)
    func updateUserProfile(displayName: String, age: Int?, bio: String?) {
        guard let uid = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ユーザーが見つかりません。"
            self.showErrorAlert = true
            return
        }
        
        self.isLoading = true
        self.errorMessage = nil
        self.successMessage = nil
        
        let userRef = db.collection("users").document(uid)
        
        // 更新データの作成
        var updateData: [String: Any] = [
            "display_name": displayName,
            "lastUpdated": Timestamp(date: Date())
        ]
        
        if let age = age { updateData["age"] = age }
        if let bio = bio { updateData["bio"] = bio }
        
        // Taskで非同期実行
        Task {
            do {
                // await で完了を待機
                try await userRef.updateData(updateData)
                
                // 成功時の処理
                self.isLoading = false
                self.successMessage = "プロフィールを更新しました"
                
                // 最新データを再取得
                self.fetchUserProfile()
                
            } catch {
                // 失敗時の処理
                self.isLoading = false
                self.errorMessage = "プロフィールの更新に失敗しました: \(error.localizedDescription)"
                self.showErrorAlert = true
            }
        }
    }
    
    // MARK: - FCMトークン削除 (ログアウト時用)
    // 【追加】このメソッドをサインアウト直前に呼び出してください
    func deleteFCMToken() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        
        // 1. 現在の端末のFCMトークンを取得
        guard let token = try? await Messaging.messaging().token() else {
            print("DEBUG: FCM token not found locally.")
            return
        }
        
        // 2. Firestoreのサブコレクションから削除
        // ※ 注意: 保存時に作成したコレクション名("fcm_tokens"など)とフィールド名("fcmToken"など)に合わせてください
        // ここでは一般的な "fcm_tokens" コレクションの "fcmToken" フィールドと仮定して実装しています
        let tokensRef = db.collection("users").document(uid).collection("fcm_tokens")
        
        do {
            // トークンが一致するドキュメントを検索して削除
            let snapshot = try await tokensRef.whereField("fcmToken", isEqualTo: token).getDocuments()
            
            for document in snapshot.documents {
                try await document.reference.delete()
                print("DEBUG: Deleted FCM token doc: \(document.documentID)")
            }
            print("DEBUG: FCM token deletion process completed.")
            
        } catch {
            print("DEBUG: Failed to delete FCM token from Firestore: \(error)")
        }
    }
}
