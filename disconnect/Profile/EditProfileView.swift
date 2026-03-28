import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

struct EditProfileView: View {
    @ObservedObject var profileViewModel: ProfileViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var displayName = ""
    @State private var bio = ""
    @State private var isSaving = false
    @State private var showAvatarBuilder = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {

                        // アバター
                        VStack(spacing: 8) {
                            ZStack(alignment: .bottomTrailing) {
                                if let config = profileViewModel.userProfile?.avatarConfig {
                                    AvatarView(config: config, size: 96)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                                } else if let iconUrl = profileViewModel.userProfile?.icon_url,
                                          let url = URL(string: iconUrl) {
                                    AsyncImage(url: url) { img in
                                        img.resizable().scaledToFill()
                                            .frame(width: 96, height: 96)
                                            .clipShape(Circle())
                                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                                    } placeholder: {
                                        Circle().fill(Color.gray.opacity(0.3))
                                            .frame(width: 96, height: 96)
                                    }
                                } else {
                                    Circle().fill(Color.gray.opacity(0.3))
                                        .frame(width: 96, height: 96)
                                }

                                Button(action: { showAvatarBuilder = true }) {
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 13, weight: .bold))
                                        .foregroundColor(.white)
                                        .padding(7)
                                        .background(Circle().fill(Color.blue))
                                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                                }
                                .offset(x: 4, y: 4)
                            }
                            Text("タップして編集")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        .padding(.top, 16)
                        .onTapGesture { showAvatarBuilder = true }

                        // 入力フィールド
                        VStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("ユーザーネーム")
                                    .font(.caption).fontWeight(.bold)
                                    .foregroundColor(.gray)
                                TextField("表示名", text: $displayName)
                                    .padding(12)
                                    .background(Color.white.opacity(0.07))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("自己紹介")
                                    .font(.caption).fontWeight(.bold)
                                    .foregroundColor(.gray)
                                ZStack(alignment: .topLeading) {
                                    if bio.isEmpty {
                                        Text("自己紹介を入力...")
                                            .foregroundColor(.gray.opacity(0.4))
                                            .padding(.top, 8).padding(.leading, 4)
                                            .allowsHitTesting(false)
                                    }
                                    TextEditor(text: $bio)
                                        .frame(height: 100)
                                        .scrollContentBackground(.hidden)
                                        .foregroundColor(.white)
                                }
                                .padding(10)
                                .background(Color.white.opacity(0.07))
                                .cornerRadius(12)
                            }
                        }
                        .padding(.horizontal, 20)

                        // 保存ボタン
                        Button(action: save) {
                            HStack {
                                if isSaving {
                                    ProgressView().tint(.black)
                                } else {
                                    Text("保存")
                                        .font(.body).fontWeight(.bold)
                                        .foregroundColor(.black)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.white)
                            .clipShape(Capsule())
                        }
                        .disabled(isSaving || displayName.trimmingCharacters(in: .whitespaces).isEmpty)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationTitle("プロフィール編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") { dismiss() }
                        .foregroundColor(.white)
                }
            }
            .onAppear {
                displayName = profileViewModel.userProfile?.display_name ?? ""
                bio = profileViewModel.userProfile?.bio ?? ""
            }
            .sheet(isPresented: $showAvatarBuilder) {
                AvatarBuilderView { config in
                    Task { await profileViewModel.saveAvatarConfig(config) }
                }
            }
        }
    }

    private func save() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        isSaving = true
        let name = displayName.trimmingCharacters(in: .whitespaces)
        let bioText = bio.trimmingCharacters(in: .whitespaces)
        Task {
            do {
                let db = Firestore.firestore()
                try await db.collection("users").document(uid).updateData([
                    "display_name": name,
                    "bio": bioText
                ])
                await MainActor.run {
                    profileViewModel.userProfile?.display_name = name
                    profileViewModel.userProfile?.bio = bioText
                    isSaving = false
                    dismiss()
                }
            } catch {
                print("Save error: \(error)")
                await MainActor.run { isSaving = false }
            }
        }
    }
}
