import Foundation
import FirebaseFirestore
import FirebaseAuth
import SwiftUI

@MainActor
class ProfileViewModel: ObservableObject {
    
    @Published var userProfile: UserProfile?
    @Published var errorMessage: String?
    
    // ▼追加: プロフィール編集画面で必要な状態変数
    @Published var isLoading: Bool = false
    @Published var successMessage: String?
    
    private let db = Firestore.firestore()
    
    // 既存の取得メソッド（変更なし）
    func fetchUserProfile() {
        guard let uid = Auth.auth().currentUser?.uid else {
            errorMessage = "ユーザーが見つかりません。"
            return
        }
        
        let userRef = db.collection("users").document(uid)
        
        userRef.getDocument { (document, error) in
            Task {
                await MainActor.run {
                    if let error = error {
                        self.errorMessage = "プロフィールの取得に失敗しました: \(error.localizedDescription)"
                        return
                    }
                    
                    let result = Result {
                        try document?.data(as: UserProfile.self)
                    }
                    
                    switch result {
                    case .success(let profile):
                        self.userProfile = profile
                    case .failure(let error):
                        self.errorMessage = "データのデコードに失敗しました: \(error.localizedDescription)"
                    }
                }
            }
        }
    }
    
    // ▼追加: プロフィール更新メソッド
    // UserProfileモデル（スネークケース）に合わせてDBを更新します
    func updateUserProfile(displayName: String, age: Int?, country: String?, bio: String?) {
        guard let uid = Auth.auth().currentUser?.uid else {
            errorMessage = "ユーザーが見つかりません。"
            return
        }
        
        // ローディング開始
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        let userRef = db.collection("users").document(uid)
        
        // 更新データを作成
        // キー名はFirestore上のフィールド名（スネークケース）に合わせる
        var updateData: [String: Any] = [
            "display_name": displayName,
            "lastUpdated": Timestamp(date: Date()) // DateからTimestampへ変換
        ]
        
        // オプショナル値の処理
        if let age = age {
            updateData["age"] = age
        }
        
        if let country = country {
            updateData["country"] = country
        }
        
        if let bio = bio {
            updateData["bio"] = bio
        }
        
        // Firestore更新実行
        userRef.updateData(updateData) { error in
            Task {
                await MainActor.run {
                    self.isLoading = false
                    
                    if let error = error {
                        self.errorMessage = "プロフィールの更新に失敗しました: \(error.localizedDescription)"
                    } else {
                        self.successMessage = "プロフィールを更新しました"
                        // 更新成功後に最新データを再取得して画面に反映させる
                        self.fetchUserProfile()
                    }
                }
            }
        }
    }
}
