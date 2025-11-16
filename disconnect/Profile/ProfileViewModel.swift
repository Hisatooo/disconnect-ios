import Foundation
import FirebaseFirestore
import FirebaseAuth
import SwiftUI // @MainActor や ObservableObject のために必要

@MainActor
class ProfileViewModel: ObservableObject {
    
    @Published var userProfile: UserProfile?
    @Published var errorMessage: String?
    
    private let db = Firestore.firestore()
    
    func fetchUserProfile() {
        // 現在ログインしているユーザーのIDを取得
        guard let uid = Auth.auth().currentUser?.uid else {
            errorMessage = "ユーザーが見つかりません。"
            return
        }
        
        let userRef = db.collection("users").document(uid)
        
        // ▼▼▼ Concurrency対応済みのコード ▼▼▼
        // (クラス自体が @MainActor のため、コールバックも MainActor で実行が試みられるが、
        //  念のため Task/MainActor.run で明示的にメインスレッドに戻すのが安全)
        userRef.getDocument { (document, error) in
            Task {
                await MainActor.run {
                    if let error = error {
                        self.errorMessage = "プロフィールの取得に失敗しました: \(error.localizedDescription)"
                        return
                    }
                    
                    // ドキュメントからデータをUserProfile構造体にデコード（変換）
                    let result = Result {
                        try document?.data(as: UserProfile.self)
                    }
                    
                    switch result {
                    case .success(let profile):
                        // ▼▼▼ 重要 ▼▼▼
                        // UserProfile.swift が正しく修正されていれば、
                        // ここで profile データが正しくデコードされます。
                        self.userProfile = profile
                    case .failure(let error):
                        self.errorMessage = "データのデコードに失敗しました: \(error.localizedDescription)"
                    }
                }
            }
        }
    }
}
