import SwiftUI

struct ScheduledSessionCard: View {
    // 外部から受け取るデータ
    let session: ScheduledSession // ※ScheduledSessionモデルが定義されている前提です
    let isReserved: Bool
    let onJoin: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    // 予約済みの場合のステータス表示
                    if isReserved {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("SCHEDULED")
                        }
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                        .padding(.bottom, 2)
                    }
                    
                    Text("RESERVED: \(session.startTimeString)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(Color.indigo.opacity(0.8))
                        .tracking(1)
                    
                    Text(session.title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Duration: \(session.duration) min")
                        .font(.subheadline)
                        .foregroundColor(Color.textSub)
                }
                
                Spacer()
                
                // 右上の閉じるボタン（未予約時のみ表示）
                if !isReserved {
                    Button(action: onCancel) {
                        Image(systemName: "xmark")
                            .foregroundColor(Color.indigo.opacity(0.6))
                            .font(.system(size: 14, weight: .bold))
                            .padding(8)
                            .background(Color.black.opacity(0.2))
                            .clipShape(Circle())
                    }
                }
            }
            
            // 予約状態によってボタンを切り替え
            if isReserved {
                // キャンセルボタン
                Button(action: onCancel) {
                    HStack {
                        Image(systemName: "xmark.circle")
                        Text("Cancel Scheduled Lock")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.red.opacity(0.8))
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            } else {
                // 参加ボタン
                Button(action: onJoin) {
                    HStack {
                        Image(systemName: "calendar.badge.clock")
                        Text("Join Session & Schedule Lock")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.indigo)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
        }
        .padding(16)
        .background(
            // 予約済みなら背景色を微調整
            isReserved ? Color.green.opacity(0.1) : Color.indigo.opacity(0.15)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(
                    isReserved ? Color.green.opacity(0.5) : Color.indigo.opacity(0.5),
                    lineWidth: 1
                )
        )
        .cornerRadius(16)
    }
}