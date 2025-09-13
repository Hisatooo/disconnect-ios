import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import Combine
import GoogleSignIn
import UIKit // ◀️ ViewControllerを扱うためにUIKitをインポート

class AuthViewModel: ObservableObject {
    
    @Published var user: FirebaseAuth.User?
    @Published var errorMessage: String?
    @Published var userProfileExists: Bool? = nil
    
    private var authStateHandle: AuthStateDidChangeListenerHandle?
    
    init() {
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            self?.user = user
            if user != nil {
                self?.checkIfUserProfileExists()
            } else {
                self?.userProfileExists = nil
            }
        }
    }
    
    deinit {
        if let handle = authStateHandle {
            Auth.auth().removeStateDidChangeListener(handle)
        }
    }
    
    func signOut() {
        GIDSignIn.sharedInstance.signOut()
        do {
            try Auth.auth().signOut()
            print("サインアウトに成功しました。")
        } catch let signOutError as NSError {
            self.errorMessage = "サインアウトに失敗しました: \(signOutError.localizedDescription)"
        }
    }
    
    func signInWithGoogle() {
        errorMessage = nil
        
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            let message = "Firebase clientIDが見つかりませんでした。"
            print(message)
            self.errorMessage = message
            return
        }
        
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        // 3. 一番手前に表示されているViewControllerを確実に見つける
        guard let presentingViewController = getTopViewController() else {
            let message = "ViewControllerが見つかりませんでした。"
            print(message)
            self.errorMessage = message
            return
        }
        
        // 4. GoogleサインインのUIを表示
        GIDSignIn.sharedInstance.signIn(withPresenting: presentingViewController) { result, error in
            if let error = error {
                let message = "Googleサインインに失敗しました: \(error.localizedDescription)"
                print(message)
                self.errorMessage = message
                return
            }
            
            guard let user = result?.user else {
                let message = "Googleユーザー情報の取得に失敗しました。"
                print(message)
                self.errorMessage = message
                return
            }
            
            // 5. Firebaseの認証情報を作成
            guard let idToken = user.idToken?.tokenString else {
                let message = "IDトークンが取得できませんでした。"
                print(message)
                self.errorMessage = message
                return
            }

            let credential = GoogleAuthProvider.credential(withIDToken: idToken,
                                                             accessToken: user.accessToken.tokenString)
            
            // 6. Firebaseにサインイン
            Auth.auth().signIn(with: credential) { authResult, error in
                if let error = error {
                    let message = "FirebaseへのGoogleサインインに失敗しました: \(error.localizedDescription)"
                    print(message)
                    self.errorMessage = message
                    return
                }
                
                // 成功すればaddStateDidChangeListenerが検知してuserプロパティが更新され、
                // プロフィールチェックが自動的に走ります。
                print("FirebaseへのGoogleサインインに成功しました: \(authResult?.user.displayName ?? "")")
            }
        }
    }
    
    // ViewControllerを探すためのヘルパー関数
    private func getTopViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            return nil
        }
        
        var topController = rootViewController
        while let presentedViewController = topController.presentedViewController {
            topController = presentedViewController
        }
        
        return topController
    }
    
    private func checkIfUserProfileExists() {
        guard let user = user else { return }
        let db = Firestore.firestore()
        let userRef = db.collection("users").document(user.uid)
        
        userRef.getDocument { document, error in
            if let document = document, document.exists {
                // ドキュメントが存在する場合
                self.userProfileExists = true
            } else {
                // ドキュメントが存在しない、またはエラーの場合
                self.userProfileExists = false
            }
        }
    }
    
    func saveUserProfile(displayName: String, age: Int, country: String) {
        guard let user = user else {
            errorMessage = "ユーザーが見つかりません。"
            return
        }
        
        let db = Firestore.firestore()
        let userRef = db.collection("users").document(user.uid)
        
        let userData: [String: Any] = [
            "display_name": displayName,
            "created_at": Timestamp(date: Date()),
            "email": user.email ?? "",
            "icon_url": user.photoURL?.absoluteString ?? "",
            "age": age,
            "country": country
        ]
        
        userRef.setData(userData, merge: true) { error in
            if let error = error {
                self.errorMessage = "プロフィールの保存に失敗しました: \(error.localizedDescription)"
            } else {
                self.userProfileExists = true
            }
        }
    }
}

