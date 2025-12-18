import SwiftUI
import UIKit

struct CustomPickerView: UIViewRepresentable {
    @Binding var selectedHour: Int
    @Binding var selectedMinute: Int

    func makeUIView(context: Context) -> UIPickerView {
        let pickerView = UIPickerView()
        pickerView.dataSource = context.coordinator
        pickerView.delegate = context.coordinator
        pickerView.backgroundColor = .clear
        return pickerView
    }

    func updateUIView(_ uiView: UIPickerView, context: Context) {
        // 外部からの変更反映
        if uiView.selectedRow(inComponent: 0) != selectedHour {
            uiView.selectRow(selectedHour, inComponent: 0, animated: false)
        }
        
        // 【修正】: 分の行計算
        // 0分 -> 0行目, 15分 -> 1行目, 30分 -> 2行目, 45分 -> 3行目
        let minuteRow = selectedMinute / 15
        
        if uiView.selectedRow(inComponent: 1) != minuteRow {
            uiView.selectRow(minuteRow, inComponent: 1, animated: false)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Coordinator
    class Coordinator: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var parent: CustomPickerView

        init(_ parent: CustomPickerView) {
            self.parent = parent
        }

        func numberOfComponents(in pickerView: UIPickerView) -> Int {
            return 2
        }

        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
            if component == 0 {
                return 24 // 時間: 0~23
            } else {
                // 【修正】: 分: 0, 15, 30, 45 の4択
                return 4
            }
        }
        
        // MARK: - Layout
        
        func pickerView(_ pickerView: UIPickerView, widthForComponent component: Int) -> CGFloat {
            return 60 // 数字部分の幅
        }

        func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat {
            return 44 // 行の高さ
        }

        // MARK: - View
        
        func pickerView(_ pickerView: UIPickerView, viewForRow row: Int, forComponent component: Int, reusing view: UIView?) -> UIView {
            let label = (view as? UILabel) ?? UILabel()
            
            let value: Int
            if component == 0 {
                value = row
            } else {
                // 【修正】: 15分刻みの表示
                // row 0 -> 00
                // row 1 -> 15
                // row 2 -> 30
                // row 3 -> 45
                value = row * 15
            }
            
            label.text = String(format: "%02d", value)
            
            label.textColor = .white
            label.textAlignment = .center
            label.font = .systemFont(ofSize: 28, weight: .semibold)
            label.backgroundColor = .clear
            
            return label
        }

        // MARK: - Selection Handling

        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            
            // 1. 選択された「時」を取得
            let hour = pickerView.selectedRow(inComponent: 0)
            
            // 2. 選択された「分」を取得
            // 【修正】: 行番号 × 15 で計算
            let minuteRow = pickerView.selectedRow(inComponent: 1)
            let minute = minuteRow * 15
            
            if parent.selectedHour != hour {
                parent.selectedHour = hour
            }
            
            if parent.selectedMinute != minute {
                parent.selectedMinute = minute
            }
        }
    }
}
