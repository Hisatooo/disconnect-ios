import Foundation
import ManagedSettings
import FamilyControls
import DeviceActivity
import Combine

@MainActor
class ScreenTimeManager: ObservableObject {
    
    // App Groupの設定 (Extensionと合わせる必要があります)
    private let userDefaultsSuiteName = "group.disconnect.Tuneout"
    
    @Published var selection = FamilyActivitySelection()
    
    private let center = DeviceActivityCenter()
    let userDefaultsKey = "ScreenTimeSelection" // App Group内で使うキー名
    
    // UIの状態管理用キー (Extensionと共通)
    let statusKey = "MonitorStatus"
    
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
    
    // ScreenTimeManager.swift

        // MARK: - スケジュールロック
        
        func scheduleRestriction(startTime: Date, endTime: Date) {
            guard endTime > Date() else { return }
            
            // 1. App GroupのUserDefaultsに時間を保存
            if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) {
                userDefaults.set(startTime, forKey: "scheduledStartTime")
                userDefaults.set(endTime, forKey: "scheduledEndTime")
                print("DEBUG: Shared start time saved: \(startTime)")
            }
            
            // 2. 念の為、現在のシールドは解除しておく（重要）
            store.shield.applications = nil
            
            // 3. DeviceActivityScheduleの設定（従来通り）
            let calendar = Calendar.current
            let startComponents = calendar.dateComponents([.hour, .minute, .second], from: startTime)
            let endComponents = calendar.dateComponents([.hour, .minute, .second], from: endTime)
            
            let schedule = DeviceActivitySchedule(
                intervalStart: startComponents,
                intervalEnd: endComponents,
                repeats: false
            )
            
            do {
                center.stopMonitoring([.scheduled])
                try center.startMonitoring(.scheduled, during: schedule)
                print("DEBUG: Monitoring started")
            } catch {
                print("DEBUG: Monitoring failed: \(error)")
            }
        }

    // MARK: - 手動ロック
    
    func startRestriction(durationInMinutes: Int) {
        let now = Date()
        let endDate = now.addingTimeInterval(TimeInterval(durationInMinutes * 60))
        
        let calendar = Calendar.current
        let startComponents = calendar.dateComponents([.hour, .minute, .second], from: now)
        let endComponents = calendar.dateComponents([.hour, .minute, .second], from: endDate)
        
        let schedule = DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: false
        )
        
        do {
            try center.startMonitoring(.manual, during: schedule)
            
            // 手動の場合は「即時」開始に近いですが、Extensionが起動するまでの一瞬の間も「waiting」としておきます
            if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) {
                userDefaults.set("waiting", forKey: statusKey)
            }
            
            print("ScreenTimeの手動監視を登録しました。")
        } catch {
            print("ScreenTimeの手動監視の開始に失敗しました: \(error)")
        }
    }
    
    // MARK: - デバッグ用 (ここを修正しました)
    func startDebugSimulation() {
        print("----- デバッグ用スケジュール登録を開始します -----")
        
        let now = Date()
        let startTime = now.addingTimeInterval(60) // 1分後に開始
        let endTime = startTime.addingTimeInterval(20 * 60) // その20分後に終了
        
        let calendar = Calendar.current
        
        // 秒(.second)まで指定することで、テストの精度を高めます
        let startComponents = calendar.dateComponents([.hour, .minute, .second], from: startTime)
        let endComponents = calendar.dateComponents([.hour, .minute, .second], from: endTime)
        
        // スケジュール定義
        let schedule = DeviceActivitySchedule(
            intervalStart: startComponents,
            intervalEnd: endComponents,
            repeats: false
        )
        
        do {
            // 念のため、既存のスケジュールを一度クリアしてから登録します
            center.stopMonitoring([.scheduled])
            
            // .scheduled という名前で登録
            try center.startMonitoring(.scheduled, during: schedule)
            
            // 【★ここが重要な追加点です★】
            // Extensionが起動するまでの間（今の例だと1分間）、UIを「待機中」にします。
            // これを書かないと、Viewはずっと「未設定」のままになってしまいます。
            if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) {
                userDefaults.set("waiting", forKey: statusKey)
            }
            
            print("✅ デバッグスケジュール登録成功")
            print("開始時刻: \(startComponents.hour!):\(startComponents.minute!):\(startComponents.second!)")
            print("終了時刻: \(endComponents.hour!):\(endComponents.minute!):\(endComponents.second!)")
            print("👉 1分後にExtension側の intervalDidStart が呼ばれ、ロックが始まります。")
            
        } catch {
            print("❌ デバッグスケジュール登録失敗: \(error.localizedDescription)")
        }
    }
    
    // MARK: - 監視停止
    func stopRestriction() {
        center.stopMonitoring([.manual, .scheduled])
        
        // シールド解除（念の為）
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        
        // ★追加: ステータスをリセット
        if let userDefaults = UserDefaults(suiteName: userDefaultsSuiteName) {
            userDefaults.set("idle", forKey: statusKey)
        }
        
        print("ScreenTimeの全監視を停止しました。")
    }
}
