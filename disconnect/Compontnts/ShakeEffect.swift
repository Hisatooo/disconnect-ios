import SwiftUI

/// 値を変更するだけでViewを左右に揺らすエフェクト
/// 汎用的に使えるため、別ファイルでの管理を推奨します
struct ShakeEffect: GeometryEffect {
    var amount: CGFloat = 10     // 揺れる幅
    var shakesPerUnit = 3        // 揺れる回数
    var animatableData: CGFloat  // アニメーションの進捗管理用データ

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX:
            amount * sin(animatableData * .pi * CGFloat(shakesPerUnit)),
            y: 0))
    }
}
