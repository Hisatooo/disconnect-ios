//
//  SettingsView.swift
//  disconnect
//
//  Created by 牛嶋　叶志朗 on 2025/09/15.
//


import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color.appBackground.ignoresSafeArea()
                
                VStack {
                    // ここに設定項目をリスト表示する (例: List, Form)
                    Text("設定画面")
                        .foregroundColor(.white)
                }
                .navigationTitle("設定")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("完了") {
                            dismiss()
                        }
                    }
                }
                .toolbarColorScheme(.dark, for: .navigationBar)
            }
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}