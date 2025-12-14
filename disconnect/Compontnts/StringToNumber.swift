import Foundation

//4桁のString型をnumberに変換する処理
extension String {
    /// 4桁の数字文字列 ("0010") を "00:10" 形式に変換する
    /// - Returns: フォーマットされた文字列。変換できない場合は "00:00" を返す
    func toTimeFormat() -> String {
        // 文字数が4文字でなければデフォルト値を返す
        guard self.count == 4 else { return "00:00" }
        
        let hours = self.prefix(2)
        let minutes = self.suffix(2)
        
        return "\(hours):\(minutes)"
    }
}
