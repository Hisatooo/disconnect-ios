import Foundation
import ManagedSettings
import FamilyControls
import DeviceActivity
import Combine

@MainActor
class ScreenTimeManager: ObservableObject {
    
    // ▼▼▼ App Group ▼▼▼
    // Xcodeの「Signing & Capabilities」で設定したApp Group IDと
    // 完全に一致させてください。
    private let userDefaultsSuiteName = "group.Tuneout.disconnect" // ★★★ 要変更 ★★★
    // ▲▲▲ App Group ▲▲▲
    
    @Published var selection = FamilyActivitySelection()
    
    private let center = DeviceActivityCenter()
    let userDefaultsKey = "ScreenTimeSelection" // App Group内で使うキー名
    private var cancellables = Set<AnyCancellable>()
    
    // シールド設定を管理するストア
    private let store = ManagedSettingsStore()
    
    init() {
        loadSelection()
        
        $selection
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] newSelection in
                self?.saveSelection(selection: newSelection)
            }
            .store(in: &cancellables)
    }
    
    // MARK: - 選択アプリの保存と読み込み (App Group対応)

    private func loadSelection() {
        if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName),
           let data = userDefaults.data(forKey: userDefaultsKey) {
            
            let decoder = JSONDecoder()
            if let savedSelection = try? decoder.decode(FamilyActivitySelection.self, from: data) {
                selection = savedSelection
                print("保存された選択内容を読み込みました。(App Group)")
                return
            }
        }
        
        self.selection = FamilyActivitySelection()
        print("保存された設定がないため、空の選択から開始します。(App Group)")
    }
    
    private func saveSelection(selection: FamilyActivitySelection) {
        if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) {
            let encoder = JSONEncoder()
            if let encoded = try? encoder.encode(selection) {
                userDefaults.set(encoded, forKey: userDefaultsKey)
                print("許可するアプリの選択内容を保存しました。(App Group)")
                print("Saving selection with \(selection.applicationTokens.count) apps. (App Group)")
            }
        } else {
            print("App GroupのUserDefaultsの初期化に失敗しました。")
        }
    }
    
    // MARK: - 認証

    func requestAuthorization() async throws {
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }
    
    // MARK: - スケジュールロック
    
    /// Firebaseから受け取ったスケジュールで、未来のロックをOSに登録する
    func scheduleRestriction(startTime: Date, endTime: Date) {
        
        guard endTime > Date() else {
            print("スケジュール終了時刻が過去です。登録をスキップします。")
            return
        }
        
        let calendar = Calendar.current
        let startComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: startTime)
        let endComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: endTime)
        
        let schedule = DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: false
        )
        
        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens,
            threshold: DateComponents(second: 1)
        )
        
        do {
            try center.startMonitoring(.scheduled, during: schedule, events: [.activity: event])
            
            // 【修正箇所1】 .specific() で包むことでエラーを解消
            store.shield.applications = selection.applicationTokens
            store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens
            
            print("ScreenTimeのスケジュール登録に成功しました。")
            print("開始: \(startTime), 終了: \(endTime)")
        } catch {
            print("ScreenTimeのスケジュール登録に失敗しました: \(error)")
        }
    }

    // MARK: - 手動ロック
    
    /// 「今すぐ」手動でロックを開始する
    func startRestriction(durationInMinutes: Int) {
        print("Starting manual restriction with \(selection.applicationTokens.count) selected apps.")
        let now = Date()
        let endDate = now.addingTimeInterval(TimeInterval(durationInMinutes * 60))
        
        let calendar = Calendar.current
        let startComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: now)
        let endComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: endDate)
        
        let schedule = DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: false
        )
        
        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens,
            threshold: DateComponents(second: 1)
        )
        
        do {
            try center.startMonitoring(.manual, during: schedule, events: [.activity: event])
            
            // 【修正箇所2】 手動ロックにもシールド適用処理を追加（これが無いとロックされません）
            store.shield.applications = selection.applicationTokens
            store.shield.applicationCategories = ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)
            store.shield.webDomains = selection.webDomainTokens
            
            print("ScreenTimeの手動監視を開始し、シールドを適用しました。")
        } catch {
            print("ScreenTimeの手動監視の開始に失敗しました: \(error)")
        }
    }
    
    // MARK: - 監視停止
    
    func stopRestriction() {
        center.stopMonitoring([.manual, .scheduled])
        
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        
        print("ScreenTimeの全監視を停止しました。")
    }
}
