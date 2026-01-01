import SwiftUI

struct DebugLogView: View {
    // ★Extensionと同じApp Group IDに書き換えてください
    let appGroupID = "group.-dis-connect"
    let debugLogKey = "debug_extension_log"
    
    @State private var logText: String = "ログ読み込み待機中..."
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Extension動作ログ")
                    .font(.headline)
                Spacer()
                // 更新ボタン
                Button(action: loadLog) {
                    Image(systemName: "arrow.clockwise")
                    Text("更新")
                }
            }
            .padding(.bottom, 5)
            
            // ログを表示するエリア
            ScrollView {
                Text(logText)
                    .font(.system(.caption, design: .monospaced)) // 等幅フォントで見やすく
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .frame(height: 200) // 高さを固定
            .background(Color.black.opacity(0.05))
            .cornerRadius(8)
            
            // ログ消去ボタン（任意）
            Button("ログを消去") {
                clearLog()
            }
            .font(.caption)
            .foregroundColor(.red)
            .padding(.top, 5)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(radius: 5)
        .padding()
        .onAppear {
            loadLog()
        }
    }
    
    // ログを読み込む関数
    private func loadLog() {
        guard let userDefaults = UserDefaults(suiteName: appGroupID) else {
            logText = "エラー: App Group (\(appGroupID)) にアクセスできません。"
            return
        }
        
        let savedLog = userDefaults.string(forKey: debugLogKey)
        logText = savedLog ?? "ログはまだありません。\nExtensionが動くとここに表示されます。"
    }
    
    // ログを消す関数
    private func clearLog() {
        if let userDefaults = UserDefaults(suiteName: appGroupID) {
            userDefaults.removeObject(forKey: debugLogKey)
            loadLog()
        }
    }
}