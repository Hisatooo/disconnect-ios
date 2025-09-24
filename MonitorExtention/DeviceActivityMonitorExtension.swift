import DeviceActivity
import FamilyControls
import ManagedSettings

// DeviceActivityMonitorExtension.swift

// デバイスアクティビティのイベントを監視し、対応する処理を実行するクラス
class MyDeviceActivityMonitor: DeviceActivityMonitor {
    
    let store = ManagedSettingsStore()
    
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // 監視が開始された時点での処理をここに書きます（今回は特に不要）
    }
    
    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        
        // 監視期間が終了したら、全てのアプリのブロック（シールド）を解除します。
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        print("監視期間が終了し、シールドを解除しました。")
    }
    
    override func eventDidReachThreshold(_ event: DeviceActivityEvent.Name, activity: DeviceActivityName) {
        super.eventDidReachThreshold(event, activity: activity)
        
        // 同期メソッド内で非同期処理を開始するためにTaskブロックを使用します
        Task {
            await MainActor.run {
                // MainActor.runブロック内では、ScreenTimeManagerは同期的に初期化できます
                let model = ScreenTimeManager()
                let selection = model.selection
                
                // 以下の処理もすべてメインスレッドで安全に実行されます
                store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
                
                if !selection.categoryTokens.isEmpty {
                    store.shield.applicationCategories = .specific(Set(selection.categoryTokens), except: Set())
                } else {
                    store.shield.applicationCategories = nil
                }
                
                store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
                
                print("閾値に達したため、選択された項目をシールドします。")
            }
        }
    }
}
