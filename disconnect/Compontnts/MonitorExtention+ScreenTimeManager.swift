import Foundation
import DeviceActivity

// このファイルはアプリ本体とMonitorExtentionの両方のターゲットに含める

extension DeviceActivityName {
    // 既存の .main を変更、または .main は残して以下2つを追加
    
    /// ユーザーが手動で「今すぐ」開始するロック用
    static let manual = Self("manual_detox")
    
    /// 管理者から配信されたスケジュールに基づくロック用
    static let scheduled = Self("scheduled_detox")
    
   
}

extension DeviceActivityEvent.Name {
    /// アプリ使用時間を監視するイベント名（これは共通でOK）
    static let activity = Self("activity")
}
