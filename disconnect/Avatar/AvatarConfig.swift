import Foundation

struct AvatarConfig: Codable, Equatable {
    var bgColor: String = "#6366F1"
    var skinColor: String = "#FDDCB5"
    var hairStyle: String = "short"
    var hairColor: String = "#1A0A00"
    var eyeStyle: String = "round"
    var browStyle: String = "normal"
    var mouthStyle: String = "smile"
    var hasGlasses: Bool = false

    static let bgColors = ["#6366F1","#3B82F6","#10B981","#F59E0B","#EC4899","#14B8A6","#EF4444","#1C1C1E","#7C3AED","#8B5CF6"]
    static let skinColors = ["#FDDCB5","#F2C18D","#E8A87C","#C68642","#8D5524","#4A2912"]
    static let hairColors = ["#1A0A00","#3D2200","#7A4419","#C9A84C","#B22222","#8A8A8A","#F5F5F5","#FF69B4"]
    static let hairStyles = ["short","long","curly","bun","buzz","none"]
    static let hairLabels = ["ショート","ロング","カーリー","お団子","バズカット","なし"]
    static let eyeStyles = ["round","almond","wide","happy"]
    static let eyeLabels = ["ラウンド","アーモンド","ワイド","ハッピー"]
    static let browStyles = ["normal","raised","thin"]
    static let browLabels = ["普通","アーチ","細め"]
    static let mouthStyles = ["smile","grin","neutral","smirk"]
    static let mouthLabels = ["スマイル","グリン","クール","スマーク"]
}
