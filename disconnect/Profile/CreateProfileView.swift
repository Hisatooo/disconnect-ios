
import SwiftUI
import PhotosUI
import FirebaseAuth
import FirebaseStorage
import UIKit

struct CreateProfileView: View {
    // 親Viewから渡されたAuthViewModelを受け取る
    @EnvironmentObject var authViewModel: AuthViewModel

    // UIの入力とバインドするState変数
    @State private var displayName: String = ""
    @State private var age: String = ""

    @State private var isLoading = false
    @State private var ageValidationError: String? = nil

    // --- ▼▼▼ 追加：アイコン作成用 ▼▼▼ ---
    @State private var avatarItem: PhotosPickerItem? = nil
    @State private var avatarSelectionToken = UUID()  // 確実に onChange 発火させるトークン
    @State private var avatarPreview: UIImage? = nil  // 選択直後のプレビュー
    @State private var uploadedIconURL: String = ""   // Storageアップロード後のdownloadURL
    @State private var isUploadingAvatar: Bool = false
    @State private var avatarErrorMessage: String? = nil
    // --- ▲▲▲ 追加：アイコン作成用 ▲▲▲ ---

    // フォームが有効かどうか
    private var isFormValid: Bool {
        !displayName.isEmpty && ageValidationError == nil
    }

    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)

            ScrollView {
                VStack(spacing: 20) {

                    Text("プロフィールを作成")
                        .font(.largeTitle).bold()
                        .foregroundColor(.white)

                    Text("最後のステップです！")
                        .foregroundColor(.gray)

                    // --- ▼▼▼ 追加：アイコン表示＋変更UI ▼▼▼ ---
                    VStack(spacing: 12) {
                        ZStack(alignment: .bottomTrailing) {
                            
                            // ① プレビューがあれば最優先
                            if let avatarPreview {
                                Image(uiImage: avatarPreview)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 3))

                            // ② アップロード済みURLがあれば表示
                            } else if !uploadedIconURL.isEmpty, let url = URL(string: uploadedIconURL) {
                                AsyncImage(url: url) { phase in
                                    switch phase {
                                    case .empty:
                                        ProgressView().tint(.white)
                                    case .success(let image):
                                        image.resizable().scaledToFill()
                                    case .failure:
                                        Image(systemName: "person.crop.circle.fill")
                                            .resizable()
                                            .scaledToFit()
                                            .foregroundColor(.gray.opacity(0.9))
                                    @unknown default:
                                        EmptyView()
                                    }
                                }
                                .frame(width: 120, height: 120)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 3))

                            // ③ それ以外はデフォルト（Google photoURL はここでは使わない）
                            } else {
                                Image(systemName: "person.crop.circle.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 120, height: 120)
                                    .foregroundColor(.gray.opacity(0.9))
                                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 2))
                            }


                            // 右下の変更ボタン（PhotosPicker）
                            PhotosPicker(selection: Binding(
                                get: { avatarItem },
                                set: { newValue in
                                    avatarItem = newValue
                                    avatarSelectionToken = UUID()
                                    print("DEBUG: CreateProfile PhotosPicker set. token updated")
                                }
                            ), matching: .images) {
                                ZStack {
                                    Circle().fill(Color.black.opacity(0.6))
                                        .frame(width: 36, height: 36)

                                    if isUploadingAvatar {
                                        ProgressView().tint(.white).scaleEffect(0.75)
                                    } else {
                                        Image(systemName: "camera.fill")
                                            .foregroundColor(.white)
                                            .font(.system(size: 14, weight: .bold))
                                    }
                                }
                                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1))
                            }
                        }

                        if let avatarErrorMessage {
                            Text(avatarErrorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                    .padding(.top, 8)
                    .onChangeCompat(of: avatarSelectionToken) { _ in
                        guard let item = avatarItem else { return }
                        Task { await pickAndUploadAvatar(item) }
                    }
                    // --- ▲▲▲ 追加：アイコン表示＋変更UI ▲▲▲ ---

                    // --- 入力フォーム全体 ---
                    VStack(spacing: 25) {

                        // 表示名
                        VStack(alignment: .leading) {
                            Text("名前")
                                .foregroundColor(.white)
                                .font(.headline)

                            TextField("表示名", text: $displayName)
                                .textContentType(.name)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(10)
                                .foregroundColor(.white)
                        }

                        // 年齢
                        VStack(alignment: .leading) {
                            Text("年齢")
                                .foregroundColor(.white)
                                .font(.headline)

                            TextField("年齢", text: $age)
                                .keyboardType(.numberPad)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(10)
                                .foregroundColor(.white)
                                .onChangeCompat(of: age) { _ in
                                    validateAge()
                                }

                            if let errorMessage = ageValidationError {
                                Text(errorMessage)
                                    .foregroundColor(.red)
                                    .font(.caption)
                            }
                        }
                    }
                    .padding(.horizontal)

                    // 保存ボタン
                    Button(action: saveProfile) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("保存して始める")
                                .bold()
                                .foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isFormValid ? Color.blue : Color.gray)
                    .cornerRadius(10)
                    .padding(.horizontal)
                    .disabled(isLoading || !isFormValid || isUploadingAvatar) // アップロード中は押せない
                }
                .padding(.top, 50)
            }
        }
        .onTapGesture {
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                            to: nil, from: nil, for: nil)
        }
        .onAppear {
            // 画面が表示されたときに、Googleアカウントの名前をdisplayNameに設定
            self.displayName = authViewModel.user?.displayName ?? ""
        }
    }

    // 年齢を検証する関数
    private func validateAge() {
        if let ageValue = Int(age) {
            if ageValue < 18 {
                ageValidationError = "18歳以下は利用できません"
            } else {
                ageValidationError = nil
            }
        } else if age.isEmpty {
            ageValidationError = nil
        } else {
            ageValidationError = "有効な数値を入力してください"
        }
    }

    // プロフィールを保存する関数
    private func saveProfile() {
        validateAge()
        guard isFormValid else { return }

        isLoading = true

        // iconURL が空なら「未設定」扱い → UIではデフォルトアイコンが表示され続ける
        authViewModel.saveUserProfile(
            displayName: displayName,
            age: Int(age) ?? 0,
            iconURL: uploadedIconURL
        )

        // ※ saveUserProfile 内で完了後に isLoading を戻す設計ならそちらに合わせてください
    }

    // MARK: - Avatar Upload

    /// 画像選択→プレビュー反映→リサイズ/圧縮→Storageアップロード→downloadURL保存
    private func pickAndUploadAvatar(_ item: PhotosPickerItem) async {
        avatarErrorMessage = nil
        isUploadingAvatar = true
        defer { isUploadingAvatar = false }

        do {
            // PhotosPickerItem -> Data（画像読み込み）[1](https://kosenjp-my.sharepoint.com/personal/te21ushijima_kumamoto_kosen-ac_jp/Documents/Microsoft%20Copilot%20Chat%20%E3%83%95%E3%82%A1%E3%82%A4%E3%83%AB/CreateProfileView.txt)
            guard let rawData = try await item.loadTransferable(type: Data.self) else {
                throw NSError(domain: "Pick", code: 1,
                              userInfo: [NSLocalizedDescriptionKey: "画像の読み込みに失敗しました"])
            }

            // プレビュー即反映
            if let preview = UIImage(data: rawData) {
                avatarPreview = preview
            }

            // リサイズ＆圧縮（あなたの UIImage+Resize.swift の resized(maxLength:) を利用）
            guard let uiImage = UIImage(data: rawData) else {
                throw NSError(domain: "Pick", code: 2,
                              userInfo: [NSLocalizedDescriptionKey: "画像データが不正です"])
            }
            let resized = uiImage.resized(maxLength: 512)
            guard let jpegData = resized.jpegData(compressionQuality: 0.8) else {
                throw NSError(domain: "Compress", code: 3,
                              userInfo: [NSLocalizedDescriptionKey: "画像圧縮に失敗しました"])
            }

            // Storageへアップロード（putData→downloadURL）[2](https://blog.csdn.net/gitblog_00526/article/details/148487343)
            let url = try await uploadAvatarToStorage(jpegData: jpegData)

            // URL保存（保存ボタンで Firestore に入れる）
            uploadedIconURL = url
            avatarPreview = nil

            print("DEBUG: CreateProfile avatar uploaded. url=\(url)")

        } catch {
            avatarErrorMessage = error.localizedDescription
            print("DEBUG: CreateProfile avatar upload failed:", error)
        }
    }

    /// Storage保存先：avatars/{uid}/avatar.jpg
    private func uploadAvatarToStorage(jpegData: Data) async throws -> String {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "Auth", code: 10,
                          userInfo: [NSLocalizedDescriptionKey: "ログインが必要です"])
        }

        let ref = Storage.storage().reference().child("avatars/\(uid)/avatar.jpg")
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        // putData を完了まで待つ [2](https://blog.csdn.net/gitblog_00526/article/details/148487343)
        _ = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<StorageMetadata, Error>) in
            ref.putData(jpegData, metadata: metadata) { metadata, error in
                if let error { cont.resume(throwing: error); return }
                cont.resume(returning: metadata ?? StorageMetadata())
            }
        }

        // downloadURL を取得 [2](https://blog.csdn.net/gitblog_00526/article/details/148487343)
        let url: URL = try await withCheckedThrowingContinuation { cont in
            ref.downloadURL { url, error in
                if let url { cont.resume(returning: url) }
                else { cont.resume(throwing: error ?? URLError(.badURL)) }
            }
        }

        return url.absoluteString
    }
}
