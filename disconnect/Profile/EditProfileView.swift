
import SwiftUI
import FirebaseFirestore
import PhotosUI
import FirebaseStorage
import FirebaseAuth
import UIKit

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var profileViewModel: ProfileViewModel

    // 編集用のState変数
    @State private var displayName: String = ""
    @State private var age: String = ""

    @State private var bio: String = ""
    @State private var ageValidationError: String? = nil
    @State private var showingSuccessAlert = false

    // --- ▼▼▼ アイコン変更用 ▼▼▼ ---
    @State private var avatarItem: PhotosPickerItem? = nil
    @State private var avatarSelectionToken = UUID()     // ★確実に onChange を発火させるトークン
    @State private var avatarPreview: UIImage? = nil     // 選択直後のプレビュー
    @State private var isUploadingAvatar: Bool = false
    @State private var avatarErrorMessage: String? = nil
    // --- ▲▲▲ アイコン変更用 ▲▲▲ ---

    // 最大文字数（コメントは300になってるけど実際は150なのでそのまま）
    private let bioMaxLength = 150

    // フォーム有効判定
    private var isFormValid: Bool {
        !displayName.isEmpty && !age.isEmpty && ageValidationError == nil
    }

    var body: some View {
        NavigationView {
            ZStack {
                // --- 1. 背景デザイン ---
                LinearGradient(
                    gradient: Gradient(colors: [Color(hex: "0F2027"), Color(hex: "203A43"), Color(hex: "2C5364")]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .edgesIgnoringSafeArea(.all)

                ScrollView {
                    VStack(spacing: 30) {

                        // --- 2. プロフィール画像エリア ---
                        VStack {
                            ZStack(alignment: .bottomTrailing) {

                                // ① プレビューがあれば最優先で表示（選択直後に即反映）
                                if let avatarPreview {
                                    Image(uiImage: avatarPreview)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 110, height: 110)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 3))
                                        .shadow(color: .blue.opacity(0.5), radius: 15, x: 0, y: 5)

                                // ② なければ既存URL表示
                                } else if let userProfile = profileViewModel.userProfile, !userProfile.icon_url.isEmpty {
                                    AsyncImage(url: URL(string: userProfile.icon_url)) { image in
                                        image.resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 110, height: 110)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 3))
                                            .shadow(color: .blue.opacity(0.5), radius: 15, x: 0, y: 5)
                                    } placeholder: {
                                        ProgressView()
                                            .frame(width: 110, height: 110)
                                    }

                                // ③ なければデフォルト
                                } else {
                                    ZStack {
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: [.gray.opacity(0.3), .gray.opacity(0.1)],
                                                    startPoint: .top,
                                                    endPoint: .bottom
                                                )
                                            )
                                        Image(systemName: "person.fill")
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 40)
                                            .foregroundColor(.white.opacity(0.5))
                                    }
                                    .frame(width: 110, height: 110)
                                    .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 2))
                                }

                                // ④ 右下の変更ボタン（token方式で必ず発火）
                                PhotosPicker(selection: Binding(
                                    get: { avatarItem },
                                    set: { newValue in
                                        avatarItem = newValue
                                        avatarSelectionToken = UUID()
                                        print("DEBUG: PhotosPicker set avatarItem. token updated")
                                    }
                                ), matching: .images) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.black.opacity(0.6))
                                            .frame(width: 34, height: 34)

                                        if isUploadingAvatar {
                                            ProgressView()
                                                .tint(.white)
                                                .scaleEffect(0.7)
                                        } else {
                                            Image(systemName: "camera.fill")
                                                .foregroundColor(.white)
                                                .font(.system(size: 14, weight: .bold))
                                        }
                                    }
                                    .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1))
                                }
                            }
                        }
                        .padding(.top, 20)
                        .onChangeCompat(of: avatarSelectionToken) { _ in
                            guard let item = avatarItem else { return }
                            print("DEBUG: onChangeCompat fired -> start upload task")
                            Task { await pickAndUploadAvatar(item) }
                        }

                        // アイコン関連エラー
                        if let avatarErrorMessage {
                            Text(avatarErrorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                                .padding(.horizontal)
                        }

                        // --- 3. 入力フォームエリア ---
                        VStack(spacing: 20) {
                            // 名前入力
                            CustomTextField(
                                icon: "person.text.rectangle",
                                title: "名前",
                                placeholder: "表示名を入力",
                                text: $displayName
                            )

                            // 年齢入力
                            VStack(alignment: .leading, spacing: 5) {
                                CustomTextField(
                                    icon: "calendar",
                                    title: "年齢",
                                    placeholder: "年齢を入力",
                                    text: $age,
                                    keyboardType: .numberPad
                                )
                                .onChangeCompat(of: age) { _ in
                                    validateAge()
                                }

                                if let error = ageValidationError {
                                    Text(error)
                                        .foregroundColor(.red)
                                        .font(.caption)
                                        .padding(.leading, 10)
                                }
                            }

                            // Bio入力
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Label("自己紹介", systemImage: "text.quote")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.8))

                                    Spacer()

                                    Text("\(bio.count)/\(bioMaxLength)")
                                        .foregroundColor(bio.count >= bioMaxLength ? .red : .gray)
                                        .font(.caption2)
                                }
                                .padding(.leading, 5)

                                TextEditor(text: $bio)
                                    .frame(height: 100)
                                    .padding(8)
                                    .scrollContentBackground(.hidden)
                                    .background(.ultraThinMaterial)
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                    )
                                    .onChangeCompat(of: bio) { _ in
                                        if bio.count > bioMaxLength {
                                            bio = String(bio.prefix(bioMaxLength))
                                            let generator = UIImpactFeedbackGenerator(style: .light)
                                            generator.impactOccurred()
                                        }
                                    }
                            }
                        }
                        .padding(.horizontal)

                        // エラーメッセージ（既存）
                        if let errorMessage = profileViewModel.errorMessage {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                                .padding(.horizontal)
                        }

                        // --- 4. 保存ボタン ---
                        Button(action: saveProfile) {
                            HStack {
                                if profileViewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text("保存する")
                                        .font(.headline)
                                        .bold()
                                    Image(systemName: "checkmark.circle.fill")
                                }
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: isFormValid ? [Color.blue, Color.purple] : [Color.gray, Color.gray.opacity(0.5)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(30)
                            .shadow(color: isFormValid ? Color.blue.opacity(0.4) : Color.clear, radius: 10, x: 0, y: 5)
                        }
                        .disabled(profileViewModel.isLoading || !isFormValid)
                        .padding(.horizontal)
                        .padding(.bottom, 30)
                        .opacity(isFormValid ? 1.0 : 0.7)
                    }
                }
            }
            .dismissKeyboardOnTap()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") { dismiss() }
                        .foregroundColor(.white)
                }

                ToolbarItem(placement: .principal) {
                    Text("プロフィール編集")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .onAppear {
            if let userProfile = profileViewModel.userProfile {
                displayName = userProfile.display_name
                age = userProfile.age != nil ? "\(userProfile.age!)" : ""
                bio = userProfile.bio ?? ""
                print("DEBUG: Profile loaded onAppear. Name: \(displayName), Age: \(age)")
            } else {
                print("DEBUG: userProfile is nil onAppear.")
            }
        }
        .onChangeCompat(of: profileViewModel.successMessage) { newValue in
            if newValue != nil {
                showingSuccessAlert = true
                print("DEBUG: Success message received. Showing alert.")
            }
        }
        .alert("完了", isPresented: $showingSuccessAlert) {
            Button("OK") { dismiss() }
        } message: {
            Text(profileViewModel.successMessage ?? "プロフィールを更新しました")
        }
    }

    // MARK: - Validation / Save

    private func validateAge() {
        if let ageValue = Int(age) {
            if ageValue < 18 {
                ageValidationError = "18歳以下は利用できません"
            } else if ageValue > 120 {
                ageValidationError = "有効な年齢を入力してください"
            } else {
                ageValidationError = nil
            }
        } else if age.isEmpty {
            ageValidationError = nil
        } else {
            ageValidationError = "有効な数値を入力してください"
        }
    }

    private func saveProfile() {
        print("DEBUG: Save button pressed.")
        validateAge()

        guard isFormValid else {
            print("DEBUG: ❌ Validation failed inside saveProfile.")
            return
        }

        print("DEBUG: ✅ Form is valid. Triggering update...")
        let ageInt = Int(age)

        profileViewModel.updateUserProfile(
            displayName: displayName,
            age: ageInt,
            bio: bio.isEmpty ? nil : bio
        )
    }

    // MARK: - Avatar Upload

    /// 画像選択 → プレビュー即反映 → リサイズ＆圧縮 → Storageアップロード → Firestore(icon_url)更新
    private func pickAndUploadAvatar(_ item: PhotosPickerItem) async {
        avatarErrorMessage = nil

        // ここで最初にON（iCloudダウンロード待ち等でもユーザーに見える）
        isUploadingAvatar = true
        defer { isUploadingAvatar = false }

        print("DEBUG: pickAndUploadAvatar started")

        do {
            // 1) PhotosPickerItem -> Data
            guard let rawData = try await item.loadTransferable(type: Data.self) else {
                throw NSError(domain: "Pick", code: 1, userInfo: [NSLocalizedDescriptionKey: "画像の読み込みに失敗しました"])
            }
            print("DEBUG: loadTransferable succeeded. bytes=\(rawData.count)")

            // 2) プレビュー即反映
            if let preview = UIImage(data: rawData) {
                avatarPreview = preview
            } else {
                print("DEBUG: UIImage(data:) failed")
            }

            // 3) リサイズ＆圧縮（UIImage+Resize.swift の resized(maxLength:) を利用）
            guard let uiImage = UIImage(data: rawData) else {
                throw NSError(domain: "Pick", code: 2, userInfo: [NSLocalizedDescriptionKey: "画像データが不正です"])
            }

            let resized = uiImage.resized(maxLength: 512)
            guard let jpegData = resized.jpegData(compressionQuality: 0.8) else {
                throw NSError(domain: "Compress", code: 3, userInfo: [NSLocalizedDescriptionKey: "画像圧縮に失敗しました"])
            }
            print("DEBUG: resized+compressed. bytes=\(jpegData.count)")

            // 4) Storageへアップロード → downloadURL取得
            let downloadURL = try await uploadAvatarToStorage(jpegData: jpegData)
            print("DEBUG: upload success. url=\(downloadURL)")

            // 5) Firestoreの users/{uid} に icon_url を保存（ViewModel経由）
            try await profileViewModel.updateUserIconURL(iconURL: downloadURL)
            print("DEBUG: Firestore icon_url updated")

            // 6) 再取得が終わったらプレビューを消す（既存URL表示に戻る）
            avatarPreview = nil

        } catch {
            avatarErrorMessage = error.localizedDescription
            print("DEBUG: ❌ Avatar flow failed:", error)
        }
    }

    /// Storage保存先：avatars/{uid}/avatar.jpg
    private func uploadAvatarToStorage(jpegData: Data) async throws -> String {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw NSError(domain: "Auth", code: 10, userInfo: [NSLocalizedDescriptionKey: "ログインが必要です"])
        }

        let ref = Storage.storage().reference().child("avatars/\(uid)/avatar.jpg")

        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        // putData（completion版）を async/await にラップ
        _ = try await withCheckedThrowingContinuation { (cont: CheckedContinuation<StorageMetadata, Error>) in
            ref.putData(jpegData, metadata: metadata) { metadata, error in
                if let error { cont.resume(throwing: error); return }
                cont.resume(returning: metadata ?? StorageMetadata())
            }
        }

        let url: URL = try await withCheckedThrowingContinuation { cont in
            ref.downloadURL { url, error in
                if let url { cont.resume(returning: url) }
                else { cont.resume(throwing: error ?? URLError(.badURL)) }
            }
        }

        return url.absoluteString
    }
}

// MARK: - iOS17 onChange 互換ラッパー（警告回避 & iOS16以下もOK）
extension View {
    @ViewBuilder
    func onChangeCompat<V: Equatable>(of value: V, perform action: @escaping (V) -> Void) -> some View {
        if #available(iOS 17.0, *) {
            self.onChange(of: value) { _, newValue in
                action(newValue)
            }
        } else {
            self.onChange(of: value, perform: action)
        }
    }
}

// --- デザイン用ヘルパーコンポーネント ---
struct CustomTextField: View {
    let icon: String
    let title: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundColor(.white.opacity(0.8))
                .padding(.leading, 5)

            HStack {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .foregroundColor(.white)
                    .accentColor(.cyan)
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
}
