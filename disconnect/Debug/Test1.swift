import SwiftUI
import FirebaseFirestore

struct Test1View: View {
    
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    // ★ App GroupのUserDefaultsを直接監視します
    // これにより、Extensionが裏で値を書き換えると自動的にUIが更新されます
    @AppStorage("MonitorStatus", store: UserDefaults(suiteName: "group.-dis-connect"))
    var monitorStatus: String = "idle" // 初期値
    
    @State private var feedbackMessage = ""

    // ステータスに応じた表示テキストと色
    var statusDisplay: (text: String, color: Color, icon: String) {
        switch monitorStatus {
        case "waiting":
            return ("ロック待機中...", .orange, "clock")
        case "locked":
            return ("アプリロック中", .red, "lock.fill")
        case "finished":
            return ("ロック終了", .green, "checkmark.circle.fill")
        default:
            return ("未設定", .gray, "minus.circle")
        }
    }

    var body: some View {
        VStack(spacing: 30) {
            
            // --- ステータス表示エリア ---
            VStack(spacing: 10) {
                Text("現在のステータス")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                
                HStack {
                    Image(systemName: statusDisplay.icon)
                    Text(statusDisplay.text)
                }
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(statusDisplay.color)
                .padding()
                .background(statusDisplay.color.opacity(0.1))
                .cornerRadius(12)
                
                // 状態確認用の生データ表示（デバッグ用）
                Text("Raw Value: \(monitorStatus)")
                    .font(.caption2)
                    .foregroundStyle(.gray)
            }
            .padding()
            .background(Color(uiColor: .systemGroupedBackground))
            .cornerRadius(15)
            
            Divider()
            
            // --- デバッグ操作エリア ---
            VStack(spacing: 20) {
                Text("デバッグ操作")
                    .font(.headline)
                
                Button(action: {
                    // デバッグ関数を発火
                    screenTimeManager.startDebugSimulation()
                    feedbackMessage = "スケジュールを登録しました。\n数秒後にロックが開始されます。"
                }) {
                    VStack {
                        Text("今すぐ20分ロックを開始")
                            .fontWeight(.bold)
                        Text("(デバッグ用シミュレーション)")
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                
                // リセットボタン（テストをやり直したい時用）
                Button("ステータスをリセット") {
                    monitorStatus = "idle"
                    screenTimeManager.stopRestriction()
                    feedbackMessage = "ステータスをリセットしました"
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal)
            
            // フィードバックメッセージ
            if !feedbackMessage.isEmpty {
                Text(feedbackMessage)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding()
            }
            
            Spacer()
        }
        .padding()
    }
}
