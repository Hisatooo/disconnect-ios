import SwiftUI

struct ScheduledSessionCard: View {
    let session: ScheduledSession
    let isJoined: Bool
    let onAction: () -> Void
    let onDismiss: () -> Void
    
    var body: some View {
        // 現在時刻に基づいてUIを自動更新するためにTimelineViewを使用
        SwiftUI.TimelineView(.everyMinute) { context in
            let now = context.date
            
            // 状態判定
            let isEnded = now > session.endDate
            // let isStarted = now >= session.startDate // 必要であれば使用
            
            VStack(spacing: 16) {
                // 上段: タイトルと時間、(条件付き)閉じるボタン
                HStack {
                    VStack(alignment: .leading) {
                        Text(session.title)
                            .font(.headline)
                            .foregroundColor(.white)
                        Text("開始: \(session.startTimeString)")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    Spacer()
                    
                    // ★修正1: 終了している場合のみ ×ボタンを表示
                    if isEnded {
                        Button(action: onDismiss) {
                            Image(systemName: "xmark")
                                .foregroundColor(.gray)
                                .padding(8) // タップ領域を少し広げる
                        }
                        .transition(.opacity)
                    }
                }
                
                // 下段: メインアクションボタン
                Button(action: {
                    if !isEnded {
                        onAction()
                    }
                }) {
                    // 文言の切り替え
                    Text(isEnded ? "本日のセッションは終了" : (isJoined ? "キャンセル" : "参加する"))
                        .font(.headline)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            // ★修正2: 色のロジック変更
                            // 終了 -> グレー
                            // 参加中 -> 赤 (キャンセル)
                            // 未参加 (開催前 or 開催中) -> 緑 (参加)
                            isEnded ? Color.gray.opacity(0.3) :
                            (isJoined ? Color.red.opacity(0.8) : Color.green.opacity(0.8))
                        )
                        .foregroundColor(isEnded ? .gray : .white)
                        .cornerRadius(12)
                }
                .disabled(isEnded) // 終了時はボタンを押せなくする
            }
            .padding()
            .background(Color(UIColor.systemGray6).opacity(0.15))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

// MARK: - Preview

#Preview {
    // 日付計算用ヘルパー
    let now = Date()
    
    // 1. 未来 (開催前)
    let futureSession = ScheduledSession(
        duration: 120,
        startTimeString: "21:00",
        title: "開催前セッション",
        startDate: now.addingTimeInterval(3600), // 1時間後
        endDate: now.addingTimeInterval(7200)
    )
    
    // 2. 現在進行中 (開催中)
    let activeSession = ScheduledSession(
        duration: 120,
        startTimeString: "19:00",
        title: "開催中セッション",
        startDate: now.addingTimeInterval(-1800), // 30分前開始
        endDate: now.addingTimeInterval(3600)     // 1時間後終了
    )
    
    // 3. 過去 (終了済み)
    let endedSession = ScheduledSession(
        duration: 60,
        startTimeString: "07:00",
        title: "終了済みセッション",
        startDate: now.addingTimeInterval(-7200),
        endDate: now.addingTimeInterval(-3600)    // 1時間前終了
    )
    
    return ZStack {
        Color.black.edgesIgnoringSafeArea(.all)
        
        ScrollView {
            VStack(spacing: 30) {
                
                // ケースA: 開催前・未参加 (×なし・緑ボタン)
                VStack(alignment: .leading) {
                    Text("開催前 (未参加)").foregroundColor(.white)
                    ScheduledSessionCard(
                        session: futureSession,
                        isJoined: false,
                        onAction: {},
                        onDismiss: {}
                    )
                }
                
                // ケースB: 開催中・未参加 (×なし・緑ボタン)
                VStack(alignment: .leading) {
                    Text("開催中 (未参加 / 途中参加)").foregroundColor(.white)
                    ScheduledSessionCard(
                        session: activeSession,
                        isJoined: false,
                        onAction: {},
                        onDismiss: {}
                    )
                }
                
                // ケースC: 参加中 (×なし・赤ボタン)
                VStack(alignment: .leading) {
                    Text("参加中 (キャンセル)").foregroundColor(.white)
                    ScheduledSessionCard(
                        session: activeSession, // 開催中
                        isJoined: true,         // 参加フラグON
                        onAction: {},
                        onDismiss: {}
                    )
                }
                
                // ケースD: 終了後 (×あり・グレー無効)
                VStack(alignment: .leading) {
                    Text("終了後 (×ボタン出現)").foregroundColor(.white)
                    ScheduledSessionCard(
                        session: endedSession,
                        isJoined: false,
                        onAction: {},
                        onDismiss: {}
                    )
                }
            }
            .padding()
        }
    }
}
