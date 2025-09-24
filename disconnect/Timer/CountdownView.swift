import SwiftUI

// MARK: - Countdown View (Active Session)
struct CountdownView: View {
    // ViewModelから受け取るデータ
    let remainingTimeInterval: TimeInterval
    let totalDuration: TimeInterval
    let timeString: String // hh:mm:ss 形式の文字列
    let endSessionAction: () -> Void
    
    var body: some View {
        VStack(spacing: 40) {
            ZStack {
                // Background Ring
                Circle()
                    .stroke(Color.gray.opacity(0.3), lineWidth: 20)

                // Progress Ring
                Circle()
                    .trim(from: 0, to: progress())
                    .stroke(
                        LinearGradient(colors: [.blue, .purple], startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: 20, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear, value: remainingTimeInterval)

                // Countdown Text (ViewModelから渡された文字列を表示)
                Text(timeString)
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
            }
            .frame(width: 280, height: 280)
            .shadow(color: .blue.opacity(0.3), radius: 20, x: 0, y: 0)

            Button(action: endSessionAction) {
                Text("End Session")
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 40)
                    .background(Color.white.opacity(0.1))
                    .clipShape(Capsule())
                    .overlay(Capsule().stroke(Color.white.opacity(0.2), lineWidth: 1))
            }
        }
    }
    
    private func progress() -> CGFloat {
        // totalDurationが0の場合のクラッシュを防ぐ
        guard totalDuration > 0 else { return 0 }
        return max(0, CGFloat(remainingTimeInterval / totalDuration))
    }
}


// ▼▼▼ 以下を追記 ▼▼▼
#Preview {
    // プレビューの見た目をアプリの実行時に近づけるため、背景色を設定します
    ZStack {
        // 背景を暗い色に設定
        Color.black.ignoresSafeArea()

        // CountdownViewにプレビュー用のサンプルデータを渡して表示します
        CountdownView(
            remainingTimeInterval: 2700, // 例: 残り45分 (秒単位)
            totalDuration: 3600,         // 例: 全体の時間 60分 (秒単位)
            timeString: "00:45:00",      // 例: 表示する時間文字列
            endSessionAction: {
                // プレビューでボタンが押されたときの動作
                print("End Session button was tapped in preview.")
            }
        )
    }
}
