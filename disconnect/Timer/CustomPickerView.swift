//
//  CustomPickerView.swift
//  disconnect
//
//  Created by 牛嶋　叶志朗 on 2025/09/06.
//


import SwiftUI
import UIKit

struct CustomPickerView: UIViewRepresentable {
    // SwiftUI側から選択された時間・分を受け取るためのBinding
    @Binding var selectedHour: Int
    @Binding var selectedMinute: Int

    // MARK: - UIViewRepresentable Stubs

    // UIKitのViewを生成し、初期設定を行う
    func makeUIView(context: Context) -> UIPickerView {
        let pickerView = UIPickerView()
        pickerView.dataSource = context.coordinator
        pickerView.delegate = context.coordinator
        return pickerView
    }

    // SwiftUI側の状態が更新されたときに、UIKitのViewに反映させる
    func updateUIView(_ uiView: UIPickerView, context: Context) {
        // 外部から値が変更された場合にピッカーの表示を更新
        uiView.selectRow(selectedHour, inComponent: 0, animated: false)
        uiView.selectRow(selectedMinute, inComponent: 1, animated: false)
    }

    // Coordinator（デリゲート役）を生成する
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    // MARK: - Coordinator
    
    // UIPickerViewのデータソースとデリゲートの役割を担うクラス
    class Coordinator: NSObject, UIPickerViewDataSource, UIPickerViewDelegate {
        var parent: CustomPickerView

        init(_ parent: CustomPickerView) {
            self.parent = parent
        }

        // --- UIPickerViewDataSource ---
        
        // ピッカーの列（コンポーネント）の数を返す
        func numberOfComponents(in pickerView: UIPickerView) -> Int {
            return 2 // 時間と分の2列
        }

        // 各列の行の数を返す
        func pickerView(_ pickerView: UIPickerView, numberOfRowsInComponent component: Int) -> Int {
            switch component {
            case 0:
                return 24 // 時間は0-23
            case 1:
                return 60 // 分は0-59
            default:
                return 0
            }
        }

        // --- UIPickerViewDelegate ---

        // 各行に表示するViewをカスタマイズする (★ここが重要★)
        func pickerView(_ pickerView: UIPickerView, viewForRow row: Int, forComponent component: Int, reusing view: UIView?) -> UIView {
            let label = UILabel()
            
            // 時間と分で表示形式を調整
            if component == 0 {
                label.text = "\(row)"
            } else {
                label.text = String(format: "%02d", row)
            }
            
            label.textColor = .white // 👈 文字色を白に設定
            label.textAlignment = .center
            label.font = .systemFont(ofSize: 24, weight: .bold)
            
            return label
        }

        // ユーザーがピッカーの行を選択したときに呼ばれる
        func pickerView(_ pickerView: UIPickerView, didSelectRow row: Int, inComponent component: Int) {
            if component == 0 {
                parent.selectedHour = row // 時間のBindingを更新
            } else {
                parent.selectedMinute = row // 分のBindingを更新
            }
        }
        
        // 行の高さを設定
        func pickerView(_ pickerView: UIPickerView, rowHeightForComponent component: Int) -> CGFloat {
            return 40
        }
    }
}