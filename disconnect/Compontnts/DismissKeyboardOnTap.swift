import SwiftUI

extension View {
    /// キーボード以外の場所をタップした時にキーボードを閉じるための ViewModifier
    func dismissKeyboardOnTap() -> some View {
        self.modifier(DismissKeyboardOnTapModifier())
    }
}

/// 画面タップでキーボードを閉じるロジック本体 (ViewModifier)
private struct DismissKeyboardOnTapModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .onTapGesture {
                // 現在フォーカスが当たっている（キーボードを出している）Viewからフォーカスを外す
                UIApplication.shared.sendAction(
                    #selector(UIResponder.resignFirstResponder),
                    to: nil,
                    from: nil,
                    for: nil
                )
            }
    }
}
