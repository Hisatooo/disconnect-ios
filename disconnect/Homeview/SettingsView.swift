import SwiftUI

struct SettingsView: View {
    // シートを閉じるための環境変数
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            List {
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
                // SettingViewColorを使用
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
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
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
}
