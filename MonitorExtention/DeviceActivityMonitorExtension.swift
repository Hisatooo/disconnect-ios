import DeviceActivity
import FamilyControls
import ManagedSettings

// アプリがバックグラウンドにあっても動作する監視役
class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    
    let store = ManagedSettingsStore()
    // --- ▼▼▼ 修正箇所 ▼▼▼ ---
    // DeviceActivityCenterのインスタンスを明示的に作成
    let center = DeviceActivityCenter()
    // --- ▲▲▲ 修正箇所 ▲▲▲ ---
    
    // 監視が開始されたときに呼ばれる
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        
        // 監視しているイベントを取得
        let events = center.events(for: activity)
        
        // --- ▼▼▼ 修正箇所 ▼▼▼ ---
        // イベント名を正しく参照するように修正
        let applications = events[.activity]?.applications ?? []
        let categories = events[.activity]?.categories ?? []
        let webDomains = events[.activity]?.webDomains ?? []
        // --- ▲▲▲ 修正箇所 ▲▲▲ ---
        
        // 取得した情報を使ってアプリをブロック（シールド）する
        store.shield.applications = applications.isEmpty ? nil : applications
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        store.shield.webDomains = webDomains.isEmpty ? nil : webDomains
    }
    
    // 監視が終了したときに呼ばれる
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        
        // 全てのブロックを解除する
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
    }
}

