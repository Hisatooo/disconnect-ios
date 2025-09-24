//
//  UserProfile.swift
//  disconnect
//
//  Created by 牛嶋　叶志朗 on 2025/09/08.
//


import Foundation
import FirebaseFirestore
import FirebaseAuth

// Firestoreのデータをマッピングするための構造体
struct UserProfile: Codable {
    let display_name: String
    let created_at: Timestamp
    let email: String
    let icon_url: String
    let age: Int
    let country: String
}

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
        
        userRef.getDocument { (document, error) in
            // 【修正点】ここから下の完了ハンドラ全体をTaskとMainActor.runで囲む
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
                        self.userProfile = profile
                    case .failure(let error):
                        self.errorMessage = "データのデコードに失敗しました: \(error.localizedDescription)"
                    }
                }
            }
        }
    }
}
