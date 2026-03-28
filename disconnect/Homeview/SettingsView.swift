
import SwiftUI

struct SettingsView: View {
    // シートを閉じるための環境変数
    @Environment(\.dismiss) var dismiss

    // ✅ AuthViewModelを受け取る（deleteAccount / signOut を呼ぶ）
    @EnvironmentObject var authViewModel: AuthViewModel

    // ✅ UI制御用
    @State private var showDeleteConfirm = false
    @State private var showDeleteFinalConfirm = false
    @State private var isDeleting = false

    var body: some View {
        NavigationStack {
            List {
                // MARK: - 通知設定セクション
                Section {
                    NavigationLink(destination: NotificationSettingsView()) {
                        Label {
                            Text("通知設定")
                                .foregroundColor(.white)
                        } icon: {
                            Image(systemName: "bell.fill")
                                .foregroundColor(.blue)
                        }
                    }
                } header: {
                    Text("通知")
                        .foregroundColor(.gray)
                }
                .listRowBackground(SettingViewColor.cellBackground)

                // MARK: - サポート・規約セクション
                Section {
                    // 利用規約 (URLは適宜変更してください)
                    Link(destination: URL(string: "https://google.com")!) {
                        Label {
                            Text("利用規約")
                                .foregroundColor(.white)
                        } icon: {
                            Image(systemName: "doc.text.fill")
                                .foregroundColor(.blue)
                        }
                    }

                    // プライバシーポリシー (URLは適宜変更してください)
                    Link(destination: URL(string: "https://google.com")!) {
                        Label {
                            Text("プライバシーポリシー")
                                .foregroundColor(.white)
                        } icon: {
                            Image(systemName: "shield.fill")
                                .foregroundColor(.blue)
                        }
                    }

                    // バージョン情報
                    HStack {
                        Label {
                            Text("バージョン")
                                .foregroundColor(.white)
                        } icon: {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.gray)
                        }
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.gray)
                    }
                } header: {
                    Text("サポート")
                        .foregroundColor(.gray)
                }
                .listRowBackground(SettingViewColor.cellBackground)

                // MARK: - アカウントセクション（✅追加）
                Section {
                    Button(role: .destructive) {
                        // 1段階目の確認を出す
                        showDeleteConfirm = true
                    } label: {
                        Label {
                            Text("アカウントを削除（退会）")
                                .foregroundColor(.red)
                        } icon: {
                            Image(systemName: "trash.fill")
                                .foregroundColor(.red)
                        }
                    }
                    .disabled(isDeleting)
                } header: {
                    Text("アカウント")
                        .foregroundColor(.gray)
                } footer: {
                    Text("退会すると、あなたのデータが削除されます。この操作は元に戻せません。")
                        .foregroundColor(.gray)
                }
                .listRowBackground(SettingViewColor.cellBackground)
            }
            // リスト全体のスタイル調整
            .scrollContentBackground(.hidden)
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                    .disabled(isDeleting) // 削除中は閉じさせないほうが安全
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)

            // ✅ 1段階目確認（説明）
            .alert("アカウント削除", isPresented: $showDeleteConfirm) {
                Button("キャンセル", role: .cancel) {}
                Button("削除へ進む", role: .destructive) {
                    showDeleteFinalConfirm = true
                }
            } message: {
                Text("退会すると、プロフィール・いいね・通知などのデータが削除されます。続行しますか？")
            }

            // ✅ 2段階目確認（最終）
            .alert("最終確認", isPresented: $showDeleteFinalConfirm) {
                Button("キャンセル", role: .cancel) {}
                Button("完全に削除する", role: .destructive) {
                    startDeleteAccount()
                }
            } message: {
                Text("この操作は取り消せません。本当に削除しますか？")
            }

            // ✅ 再ログインが必要な場合のアラート（AuthViewModel が showReLoginAlert を立てる想定）
            .alert("再ログインが必要です", isPresented: $authViewModel.showReLoginAlert) {
                Button("キャンセル", role: .cancel) {}
                Button("ログアウトして再ログイン", role: .destructive) {
                    // 一旦ログアウト → 再ログイン後にもう一度退会操作、がシンプルです
                    authViewModel.signOut()
                    dismiss()
                }
            } message: {
                Text("セキュリティのため、退会には再ログインが必要です。ログアウト後にログインし直してから再度お試しください。")
            }

            // ✅ エラー表示（任意）
            .alert("エラー", isPresented: .constant(authViewModel.errorMessage != nil)) {
                Button("OK", role: .cancel) {
                    authViewModel.errorMessage = nil
                }
            } message: {
                Text(authViewModel.errorMessage ?? "")
            }

            // ✅ 削除中オーバーレイ
            .overlay {
                if isDeleting {
                    ZStack {
                        Color.black.opacity(0.45).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                                .tint(.white)
                                .scaleEffect(1.1)
                            Text("アカウント削除中…")
                                .foregroundColor(.white)
                                .font(.headline)
                            Text("少し時間がかかる場合があります")
                                .foregroundColor(.gray)
                                .font(.footnote)
                        }
                        .padding(20)
                        .background(SettingViewColor.cellBackground)
                        .cornerRadius(12)
                    }
                }
            }

            // ✅ 退会が完了して user が nil になったら閉じる（任意）
            .onChange(of: authViewModel.user == nil) { _, isNil in
                if isNil {
                    isDeleting = false
                    dismiss()
                }
            }
        }
    }

    private func startDeleteAccount() {
        // 連打防止
        guard !isDeleting else { return }
        isDeleting = true

        // 実際の削除（Firestore削除 → Auth削除）は AuthViewModel.deleteAccount() 内でやる想定
        authViewModel.deleteAccount()

        // deleteAccount() が非同期完了を返さない設計なので、UI側は
        // - userがnilになったら閉じる
        // - errorMessageが出たら解除
        // - showReLoginAlert が出たら解除
        // という監視で進めます。
        // 念のため、再ログインアラートが出たらスピナー停止
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            if authViewModel.showReLoginAlert || authViewModel.errorMessage != nil {
                isDeleting = false
            }
        }
    }
}

// MARK: - 設定画面専用カラー定義
struct SettingViewColor {
    // #1C1C1E (iOSのダークモード標準背景色に近い色)
    static let cellBackground = Color(red: 28/255, green: 28/255, blue: 30/255)
}

#Preview {
    SettingsView()
        .environmentObject(AuthViewModel())
}
