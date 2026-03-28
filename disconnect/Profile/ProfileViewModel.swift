
import Foundation
import FirebaseFirestore
import FirebaseAuth
import SwiftUI
import FirebaseMessaging

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var userProfile: UserProfile?
    @Published var errorMessage: String?
    @Published var showErrorAlert: Bool = false

    // プロフィール編集画面用
    @Published var isLoading: Bool = false
    @Published var successMessage: String?

    private let db = Firestore.firestore()

    // MARK: - プロフィール取得（既存：外部から呼ぶ用）

    // MARK: - 自分の投稿履歴
    @Published var myPosts: [Post] = []

    func fetchMyPosts() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            let snapshot = try await db.collection("posts")
                .whereField("userID", isEqualTo: uid)
                .order(by: "Posts", descending: true)
                .limit(to: 30)
                .getDocuments()
            self.myPosts = try snapshot.documents.compactMap { try $0.data(as: Post.self) }
        } catch {
            print("🚨 fetchMyPosts error: \(error)")
        }
    }

    func saveAvatarConfig(_ config: AvatarConfig) async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        do {
            let data = try Firestore.Encoder().encode(config)
            try await db.collection("users").document(uid).updateData(["avatarConfig": data])
            self.userProfile?.avatarConfig = config
        } catch {
            print("🚨 saveAvatarConfig error: \(error)")
        }
    }
    func fetchUserProfile() {
        Task { await fetchUserProfileAsync() }
    }

    // MARK: - プロフィール取得（内部用 async）
    private func fetchUserProfileAsync() async {
        guard let uid = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ユーザーが見つかりません。"
            self.showErrorAlert = true
            return
        }

        self.errorMessage = nil
        self.showErrorAlert = false

        do {
            let userRef = db.collection("users").document(uid)
            let document = try await userRef.getDocument()
            let profile = try document.data(as: UserProfile.self)
            self.userProfile = profile
        } catch {
            self.errorMessage = "プロフィールの取得に失敗しました: \(error.localizedDescription)"
            self.showErrorAlert = true
            print("DEBUG: Fetch Error: \(error)")
        }
    }

    // MARK: - プロフィール更新（既存）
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

        var updateData: [String: Any] = [
            "display_name": displayName,
            "lastUpdated": Timestamp(date: Date())
        ]
        if let age = age { updateData["age"] = age }
        if let bio = bio { updateData["bio"] = bio }

        Task {
            do {
                try await userRef.updateData(updateData)
                self.isLoading = false
                self.successMessage = "プロフィールを更新しました"
                self.fetchUserProfile()
            } catch {
                self.isLoading = false
                self.errorMessage = "プロフィールの更新に失敗しました: \(error.localizedDescription)"
                self.showErrorAlert = true
            }
        }
    }

    // MARK: - アイコンURL更新（追加）
    /// Firestore の users/{uid}.icon_url を更新して、プロフィールを再取得する
    func updateUserIconURL(iconURL: String) async throws {
        guard let uid = Auth.auth().currentUser?.uid else {
            self.errorMessage = "ユーザーが見つかりません。"
            self.showErrorAlert = true
            throw NSError(domain: "Auth", code: 100, userInfo: [NSLocalizedDescriptionKey: "ユーザーが見つかりません。"])
        }

        self.errorMessage = nil
        self.showErrorAlert = false

        let userRef = db.collection("users").document(uid)

        do {
            // setData(merge:true)で icon_url だけ更新（既存フィールドを壊さない）
            try await userRef.setData([
                "icon_url": iconURL,
                "lastUpdated": Timestamp(date: Date())
            ], merge: true)

            // 反映のため再取得
            await fetchUserProfileAsync()

        } catch {
            self.errorMessage = "アイコンの更新に失敗しました: \(error.localizedDescription)"
            self.showErrorAlert = true
            throw error
        }
    }

    // MARK: - FCMトークン削除（既存）
    func deleteFCMToken() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        guard let token = try? await Messaging.messaging().token() else {
            print("DEBUG: FCM token not found locally.")
            return
        }

        let tokensRef = db.collection("users").document(uid).collection("fcm_tokens")

        do {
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
