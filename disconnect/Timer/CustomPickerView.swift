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
        
        let minuteRow = selectedMinute / 5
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
            return component == 0 ? 24 : 12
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
            
            let value = (component == 0) ? row : row * 5
            label.text = String(format: "%02d", value)
            
            label.textColor = .white
            label.textAlignment = .center
            label.font = .systemFont(ofSize: 28, weight: .semibold)
            label.backgroundColor = .clear
            
            return label
        }

        // MARK: - Selection Handling

        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            // 変数に入れ直さず、直接計算してチェックする方式に変更
            
            // 1. 選択された「時」を取得
            let hour = pickerView.selectedRow(inComponent: 0)
            
            // 2. 選択された「分」を取得 (行番号 × 5)
            let minute = pickerView.selectedRow(inComponent: 1) * 5
            
            // 3. 値が変わった場合のみ更新 (ログ抑制ガード)
            // 00:00 -> 00:05 の補正処理は削除しました
            
            if parent.selectedHour != hour {
                parent.selectedHour = hour
            }
            
            if parent.selectedMinute != minute {
                parent.selectedMinute = minute
            }
        }
    }
}
