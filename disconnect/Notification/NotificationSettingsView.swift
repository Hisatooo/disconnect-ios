import SwiftUI

struct NotificationSettingsView: View {
    @AppStorage("notif_enabled")          private var enabled          = true
    @AppStorage("notif_friendStart")      private var friendStart      = true
    @AppStorage("notif_friendEnd")        private var friendEnd        = true
    @AppStorage("notif_likes")           private var likes            = true
    @AppStorage("notif_comments")        private var comments         = true

    var body: some View {
        List {
            // マスタートグル
            Section {
                Toggle(isOn: $enabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("通知を受け取る")
                            .foregroundColor(.white)
                        Text("すべての通知のオン/オフ")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }
                .tint(.blue)
            }
            .listRowBackground(SettingViewColor.cellBackground)

            // フレンドのデトックス
            Section {
                Toggle("デトックス開始通知", isOn: $friendStart)
                    .foregroundColor(.white)
                    .tint(.blue)
                    .disabled(!enabled)

                Toggle("デトックス終了通知", isOn: $friendEnd)
                    .foregroundColor(.white)
                    .tint(.blue)
                    .disabled(!enabled)
            } header: {
                Text("フレンドのデトックス")
                    .foregroundColor(.gray)
            }
            .listRowBackground(SettingViewColor.cellBackground)

            // ソーシャル
            Section {
                Toggle("いいね", isOn: $likes)
                    .foregroundColor(.white)
                    .tint(.blue)
                    .disabled(!enabled)

                Toggle("コメント", isOn: $comments)
                    .foregroundColor(.white)
                    .tint(.blue)
                    .disabled(!enabled)
            } header: {
                Text("ソーシャル")
                    .foregroundColor(.gray)
            }
            .listRowBackground(SettingViewColor.cellBackground)
        }
        .scrollContentBackground(.hidden)
        .background(Color.black.ignoresSafeArea())
        .navigationTitle("通知設定")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

#Preview {
    NavigationStack {
        NotificationSettingsView()
    }
    .preferredColorScheme(.dark)
}
