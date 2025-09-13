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
                    .animation(.linear, value: remainingTimeInterval) // 1秒ごとのアニメーションは不要な場合がある

                // Countdown Text (ViewModelから渡された文字列を表示)
                Text(timeString)
                    .font(.system(size: 60, weight: .bold, design: .monospaced))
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
        // onReceiveブロックはViewModelに移動したため、ここでは削除
    }
    
    private func progress() -> CGFloat {
        // totalDurationが0の場合のクラッシュを防ぐ
        guard totalDuration > 0 else { return 0 }
        return max(0, CGFloat(remainingTimeInterval / totalDuration))
    }
    
    // formatTime関数はViewModelに移動したため、ここでは削除
}
