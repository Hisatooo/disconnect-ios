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
                // 新しく作ったCustomPickerViewを呼び出す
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
    }
}
