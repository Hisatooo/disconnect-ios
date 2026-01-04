import Foundation
import SwiftUI
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import Combine
import GoogleSignIn
import AuthenticationServices
import CryptoKit

class AuthViewModel: ObservableObject {
    
    @Published var user: FirebaseAuth.User?
    @Published var errorMessage: String?
    @Published var userProfileExists: Bool? = nil
    
    // 再ログインアラートを表示するためのフラグ
    @Published var showReLoginAlert = false
    
    // Appleログイン用のNonce一時保存
    var currentNonce: String?
    
    private var authStateHandle: AuthStateDidChangeListenerHandle?
    
    init() {
        // ユーザーの認証状態を監視
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            self?.user = user
            if let user = user {
                // ログイン状態ならプロフィールチェック
                self?.checkIfUserProfileExists()
                
                // メール確認状態を最新にするためリロード
                user.reload()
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
    
    // MARK: - Email Verification (★この機能が足りていませんでした)
    
    /// 確認メールを送信する
    func sendVerificationEmail() {
        guard let user = user else { return }
        
        user.sendEmailVerification { [weak self] error in
            if let error = error {
                self?.errorMessage = "確認メールの送信に失敗しました: \(error.localizedDescription)"
            } else {
                print("確認メールを送信しました。")
            }
        }
    }

    /// メール確認が終わったかチェックする（リロード）
    func checkEmailVerification() {
        guard let user = user else { return }
        
        // サーバーから最新情報を取得
        user.reload { [weak self] error in
            if let error = error {
                self?.errorMessage = "更新失敗: \(error.localizedDescription)"
                return
            }
            
            // userプロパティを更新してViewに通知させる
            self?.user = Auth.auth().currentUser
            
            // 確認済みならプロフィールチェックへ進む
            if self?.user?.isEmailVerified == true {
                self?.checkIfUserProfileExists()
            } else {
                self?.errorMessage = "まだメール確認が完了していないようです。"
            }
        }
    }
    
    // MARK: - Sign Out
    func signOut() {
        GIDSignIn.sharedInstance.signOut() // Googleサインアウト
        do {
            try Auth.auth().signOut() // Firebaseサインアウト
            print("サインアウトに成功しました。")
            
            // 状態をリセット
            self.errorMessage = nil
            self.userProfileExists = nil
            self.showReLoginAlert = false
            
        } catch let signOutError as NSError {
            self.errorMessage = "サインアウトに失敗しました: \(signOutError.localizedDescription)"
        }
    }
    
    // MARK: - Email Login
    func signInWithEmail(email: String, password: String) {
        errorMessage = nil
        guard !email.isEmpty, !password.isEmpty else {
            self.errorMessage = "メールアドレスとパスワードを入力してください。"
            return
        }
        
        Auth.auth().signIn(withEmail: email, password: password) { [weak self] authResult, error in
            if let error = error {
                self?.errorMessage = self?.mapAuthErrorMessage(error)
                return
            }
            print("Emailログイン成功: \(authResult?.user.uid ?? "")")
        }
    }
    
    // MARK: - Email Sign Up
    func signUpWithEmail(email: String, password: String) {
        errorMessage = nil
        guard !email.isEmpty, !password.isEmpty else {
            self.errorMessage = "メールアドレスとパスワードを入力してください。"
            return
        }
        
        Auth.auth().createUser(withEmail: email, password: password) { [weak self] authResult, error in
            if let error = error {
                self?.errorMessage = self?.mapAuthErrorMessage(error)
                return
            }
            print("Emailユーザー作成成功: \(authResult?.user.uid ?? "")")
            
            // アカウント作成成功直後に、確認メールを送信する
            self?.sendVerificationEmail()
        }
    }
    
    // MARK: - Apple Sign In
    func handleSignInWithAppleRequest(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = CryptoUtils.randomNonceString()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = CryptoUtils.sha256(nonce)
    }
    
    func handleSignInWithAppleCompletion(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            if let appleIDCredential = authorization.credential as? ASAuthorizationAppleIDCredential {
                
                guard let nonce = currentNonce else {
                    fatalError("Invalid state: A login callback was received, but no login request was sent.")
                }
                
                guard let appleIDToken = appleIDCredential.identityToken,
                      let idTokenString = String(data: appleIDToken, encoding: .utf8) else {
                    print("Unable to fetch identity token")
                    return
                }
                
                let credential = OAuthProvider.appleCredential(
                    withIDToken: idTokenString,
                    rawNonce: nonce,
                    fullName: nil
                )
                
                Auth.auth().signIn(with: credential) { [weak self] (authResult, error) in
                    if let error = error {
                        self?.errorMessage = "Appleログイン連携失敗: \(error.localizedDescription)"
                        return
                    }
                    print("Appleサインイン成功: \(authResult?.user.uid ?? "")")
                    self?.user = authResult?.user
                    self?.checkIfUserProfileExists()
                }
            }
        case .failure(let error):
            self.errorMessage = "Appleサインイン失敗: \(error.localizedDescription)"
        }
    }
    
    // MARK: - Google Sign In
    func signInWithGoogle() {
        errorMessage = nil
        
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            self.errorMessage = "Firebase clientIDが見つかりませんでした。"
            return
        }
        
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        guard let presentingViewController = getTopViewController() else {
            self.errorMessage = "ViewControllerが見つかりませんでした。"
            return
        }
        
        GIDSignIn.sharedInstance.signIn(withPresenting: presentingViewController) { result, error in
            if let error = error {
                self.errorMessage = "Googleサインインに失敗しました: \(error.localizedDescription)"
                return
            }
            
            guard let user = result?.user,
                  let idToken = user.idToken?.tokenString else {
                self.errorMessage = "Googleユーザー情報の取得に失敗しました。"
                return
            }
            
            let credential = GoogleAuthProvider.credential(withIDToken: idToken,
                                                           accessToken: user.accessToken.tokenString)
            
            Auth.auth().signIn(with: credential) { authResult, error in
                if let error = error {
                    self.errorMessage = "FirebaseへのGoogleサインインに失敗しました: \(error.localizedDescription)"
                    return
                }
                print("FirebaseへのGoogleサインインに成功しました: \(authResult?.user.displayName ?? "")")
            }
        }
    }
    
    // MARK: - Helpers & Firestore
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
                self.userProfileExists = true
            } else {
                self.userProfileExists = false
            }
        }
    }
    
    func saveUserProfile(displayName: String, age: Int) {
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
            "age": age
        ]
        
        userRef.setData(userData, merge: true) { error in
            if let error = error {
                self.errorMessage = "プロフィールの保存に失敗しました: \(error.localizedDescription)"
            } else {
                self.userProfileExists = true
            }
        }
    }
    
    // MARK: - Account Deletion
    func deleteAccount() {
        guard let user = user else { return }
        
        // ログインから時間が経っているかチェック
        if let lastSignInDate = user.metadata.lastSignInDate {
            let timeInterval = Date().timeIntervalSince(lastSignInDate)
            if timeInterval > 300 {
                DispatchQueue.main.async {
                    self.showReLoginAlert = true
                }
                return
            }
        }

        let uid = user.uid
        let db = Firestore.firestore()
        let subcollectionNames = ["likedPosts", "tokens", "notifications"]
        
        Task {
            do {
                await MainActor.run { self.errorMessage = nil }
                
                // サブコレクション削除
                for collectionName in subcollectionNames {
                    let collectionRef = db.collection("users").document(uid).collection(collectionName)
                    try await deleteCollection(collectionRef)
                }
                
                // プロフィール削除
                try await db.collection("users").document(uid).delete()
                
                // Auth削除
                try await user.delete()
                
                await MainActor.run {
                    self.user = nil
                    self.userProfileExists = nil
                }
                
            } catch {
                await MainActor.run {
                    let nsError = error as NSError
                    if nsError.code == 17014 {
                        self.showReLoginAlert = true
                    } else {
                        self.errorMessage = "アカウント削除失敗: \(error.localizedDescription)"
                    }
                }
            }
        }
    }
    
    private func deleteCollection(_ collectionRef: CollectionReference) async throws {
        let snapshot = try await collectionRef.getDocuments()
        guard !snapshot.documents.isEmpty else { return }
        let batch = collectionRef.firestore.batch()
        for doc in snapshot.documents {
            batch.deleteDocument(doc.reference)
        }
        try await batch.commit()
    }
    
    // MARK: - Error Handling
    private func mapAuthErrorMessage(_ error: Error) -> String {
        let nsError = error as NSError
        guard let errorCode = AuthErrorCode(rawValue: nsError.code) else {
            return "予期せぬエラー: \(error.localizedDescription)"
        }
        
        switch errorCode {
        case .invalidEmail: return "メールアドレスの形式が正しくありません。"
        case .emailAlreadyInUse: return "このメールアドレスは既に登録されています。"
        case .weakPassword: return "パスワードが短すぎます。6文字以上で設定してください。"
        case .wrongPassword: return "パスワードが間違っています。"
        case .userNotFound: return "このメールアドレスのアカウントは見つかりません。"
        case .networkError: return "通信エラーが発生しました。"
        default: return "認証エラー: \(error.localizedDescription)"
        }
    }
}
