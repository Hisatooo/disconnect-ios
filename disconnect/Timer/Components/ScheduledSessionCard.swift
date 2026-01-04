import SwiftUI

struct ScheduledSessionCard: View {
    let session: ScheduledSession
    // 呼び出し元のエラーを解消するために、デフォルト値を設定するか、必須にするか合わせます。
    // 今回はTuneOutView側で指定しているので、そのまま受け取る形にします。
    var isReserved: Bool = true
    
    let onJoin: () -> Void
    let onCancel: () -> Void
    
    // コンパイル負荷を下げるため、計算済みの色を定義
    private let accentColor = Color.indigo.opacity(0.8)
    private let closeButtonBg = Color.black.opacity(0.2)
    private let cardBg = Color.indigo.opacity(0.15)
    private let cardBorder = Color.indigo.opacity(0.5)
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("RESERVED: \(session.startTimeString)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(accentColor) // 変数を使用
                        .tracking(1)
                    
                    Text(session.title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Duration: \(session.duration) min")
                        .font(.subheadline)
                        .foregroundColor(Color.textSub) // Extensions.swiftがあればエラー消えます
                }
                
                Spacer()
                
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .foregroundColor(Color.indigo.opacity(0.6))
                        .font(.system(size: 14, weight: .bold))
                        .padding(8)
                        .background(closeButtonBg)
                        .clipShape(Circle())
                }
            }
            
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
        .padding(16)
        .background(cardBg)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(cardBorder, lineWidth: 1)
        )
        .cornerRadius(16)
    }
}
