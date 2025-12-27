import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation

// Info.plistの NSExtensionPrincipalClass で指定したクラス名と一致させてください
class MyDeviceActivityMonitor: DeviceActivityMonitor {
    
    let store = ManagedSettingsStore()
    
    // App Groupの設定
    let userDefaultsSuiteName = "group.-dis-connect"
    let userDefaultsKey = "ScreenTimeSelection" // 制限するアプリのリスト用
    let statusKey = "MonitorStatus"             // ★追加: 現在の動作状況をUIに伝える用
    
    // MARK: - 監視開始 (ロック開始)
    // スケジュールで設定した「開始時刻」になると、システムがこれを呼びます。
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        
        print("Extension: intervalDidStart - ロック処理を開始します")
        
        // 1. App GroupのUserDefaultsにアクセス
        guard let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) else {
            print("Extension: App Groupが見つかりません: \(userDefaultsSuiteName)")
            return
        }
        
        // 2. ロック対象のアプリリストを読み込む
        guard let data = userDefaults.data(forKey: userDefaultsKey) else {
            print("Extension: 保存された設定データが見つかりません")
            return
        }
        
        let decoder = JSONDecoder()
        guard let selection = try? decoder.decode(FamilyActivitySelection.self, from: data) else {
            print("Extension: データのデコードに失敗しました")
            return
        }
        
        // 3. シールド（ロック）を適用する
        // アプリ
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        
        // カテゴリ
        if !selection.categoryTokens.isEmpty {
            store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)
        } else {
            store.shield.applicationCategories = nil
        }
        
        // Webドメイン
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        
        // ★ 4. ステータスを「locked」に更新（メインアプリのUI表示用）
        userDefaults.set("locked", forKey: statusKey)
        
        print("Extension: シールド適用完了 (アプリ数: \(selection.applicationTokens.count))")
    }
    
    // MARK: - 監視終了 (ロック解除)
    // スケジュールで設定した「終了時刻」になると、システムがこれを呼びます。
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        
        print("Extension: intervalDidEnd - ロックを解除します")
        
        // 1. 全てのシールドを解除
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        
        // ★ 2. ステータスを「finished」に更新（メインアプリのUI表示用）
        if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) {
            userDefaults.set("finished", forKey: statusKey)
        }
    }
    
    // MARK: - イベント到達時
    // 今回のスケジュールロックでは使用しませんが、定義だけ残しておきます。
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        print("Extension: eventDidReachThreshold called (今回は処理なし)")
    }
}
