import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation

class MyDeviceActivityMonitor: DeviceActivityMonitor {
    
    let store = ManagedSettingsStore()
    
    // App Groupの設定
    let userDefaultsSuiteName = "group.disconnect.Tuneout"
    let userDefaultsKey = "ScreenTimeSelection"
    let statusKey = "MonitorStatus"
    
    // 時間チェック用のキー (ScreenTimeManagerと合わせる)
    let startTimeKey = "scheduledStartTime"
    
    // MARK: - 監視開始 (ロック開始)
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        
        print("Extension: intervalDidStart called for \(activity.rawValue)")
        
        guard let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) else {
            print("Extension: App Groupが見つかりません")
            return
        }
        
        // ▼▼▼ 【重要修正】 時間の再チェックロジック ▼▼▼
        
        // アクティビティ名が "scheduled" の場合のみ時間をチェックする
        // (手動開始 ".manual" の場合は即時ロックしたいのでチェックしない)
        if activity.rawValue == "scheduled" {
            if let savedStartTime = userDefaults.object(forKey: startTimeKey) as? Date {
                let now = Date()
                
                // 現在時刻が、設定開始時刻よりも「1分以上」前ならフライングとみなす
                // (数秒のズレは許容するため -60秒 しています)
                if now < savedStartTime.addingTimeInterval(-60) {
                    print("Extension: まだ開始時間ではありません。ロックをスキップします。")
                    print("Now: \(now), Scheduled: \(savedStartTime)")
                    
                    // 念の為、待機中であることを保存
                    userDefaults.set("waiting", forKey: statusKey)
                    
                    // シールドを確実に解除して終了
                    store.shield.applications = nil
                    return
                }
            }
        }
        // ▲▲▲ 修正ここまで ▲▲▲
        
        
        // --- 以下、既存のロック処理 ---
        
        print("Extension: ロック処理を適用します")
        
        guard let data = userDefaults.data(forKey: userDefaultsKey) else {
            print("Extension: 設定データなし")
            return
        }
        
        let decoder = JSONDecoder()
        guard let selection = try? decoder.decode(FamilyActivitySelection.self, from: data) else {
            print("Extension: デコード失敗")
            return
        }
        
        // アプリシールド適用
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        
        // カテゴリシールド適用
        if !selection.categoryTokens.isEmpty {
            store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)
        } else {
            store.shield.applicationCategories = nil
        }
        
        // Webシールド適用
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        
        // ステータス更新
        userDefaults.set("locked", forKey: statusKey)
        
        print("Extension: シールド適用完了")
    }
    
    // MARK: - 監視終了 (ロック解除)
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        
        print("Extension: intervalDidEnd - ロックを解除します")
        
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        
        if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) {
            userDefaults.set("finished", forKey: statusKey)
            
            // 次回のために開始時間をクリアしても良い
            userDefaults.removeObject(forKey: startTimeKey)
        }
    }
}
