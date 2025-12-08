import SwiftUI

// MARK: - Time Picker Component
struct TimePickerView: View {
    @Binding var selectedHours: Int
    @Binding var selectedMinutes: Int

    var body: some View {
        ZStack {
            // 背景のハイライトバー
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.gray.opacity(0.2))
                .frame(height: 50)
                .padding(.horizontal, 20)

            // UIKitピッカーとコロンをHStackで配置
            HStack(spacing: 0) {
                // CustomPickerViewを呼び出す
                CustomPickerView(
                    selectedHour: $selectedHours,
                    selectedMinute: $selectedMinutes
                )
                .frame(width: 150) // 表示幅を調整

            }
            // ZStackの上にコロンを直接配置して中央に表示
            Text(":")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(height: 200)
        // ★ 追加: 時間が変わるたびに「カチッ」という触覚フィードバック (.selection) を発生
        .sensoryFeedback(.selection, trigger: selectedHours)
        .sensoryFeedback(.selection, trigger: selectedMinutes)
    }
}

#Preview {
    // プレビューのためだけに、状態を保持するラッパーViewを定義する
    struct PreviewWrapper: View {
        @State private var hours = 10
        @State private var minutes = 30
        
        var body: some View {
            VStack {
                Text("選択中の時間: \(hours)時 \(minutes)分")
                    .foregroundColor(.white)
                    .padding()
                
                TimePickerView(
                    selectedHours: $hours,
                    selectedMinutes: $minutes
                )
            }
            .padding()
            .background(Color.black)
        }
    }
    
    // そのラッパーViewをプレビューとして返す
    return PreviewWrapper()
}
