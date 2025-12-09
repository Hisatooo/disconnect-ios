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
                .padding(.horizontal, 20) // 画面端からの余白

            // UIKitピッカーとコロンをHStackで配置
            // ★ポイント: ここでCustomPickerViewの幅制限を外します
            ZStack {
                CustomPickerView(
                    selectedHour: $selectedHours,
                    selectedMinute: $selectedMinutes
                )
                // 幅を指定しない（もしくはmaxWidth: .infinity）ことで、
                // タッチ判定が画面の横幅いっぱいに広がります
                .frame(maxWidth: .infinity)
                .clipped()

                // コロンを上に重ねる (User Interactionを無効化してタッチを透過させる)
                Text(":")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .allowsHitTesting(false) // コロンの上を触っても裏のPickerが反応するようにする
            }
        }
        .frame(height: 200)
    }
}

#Preview {
    struct PreviewWrapper: View {
        @State private var hours = 10
        @State private var minutes = 30
        
        var body: some View {
            VStack {
                Text("選択中の時間: \(hours)時 \(minutes)分")
                    .foregroundColor(.white)
                
                TimePickerView(
                    selectedHours: $hours,
                    selectedMinutes: $minutes
                )
            }
            .padding()
            .background(Color.black)
        }
    }
    return PreviewWrapper()
}
