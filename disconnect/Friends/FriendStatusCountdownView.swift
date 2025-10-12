import SwiftUI

struct FriendStatusCountdownView: View {
    // 外部から終了時刻を受け取る
    let endTime: Date
    
    // 現在の残り時間を保持するための状態変数
    @State private var remainingTime: TimeInterval
    
    // 1秒ごとに時間を更新するためのタイマー
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    // イニシャライザで、最初に表示する残り時間を計算
    init(endTime: Date) {
        self.endTime = endTime
        _remainingTime = State(initialValue: max(0, endTime.timeIntervalSinceNow))
    }
    
    var body: some View {
        Text(timeString(from: remainingTime))
            .onReceive(timer) { _ in
                // 1秒ごとに残り時間を更新
                remainingTime = max(0, endTime.timeIntervalSinceNow)
            }
    }
    
    // TimeInterval（秒数）を "HH:mm:ss" 形式の文字列に変換する関数
    private func timeString(from timeInterval: TimeInterval) -> String {
        if timeInterval <= 0 {
            return "00:00:00"
        }
        let hours = Int(timeInterval) / 3600
        let minutes = (Int(timeInterval) % 3600) / 60
        let seconds = Int(timeInterval) % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }
}
