import Foundation
import ManagedSettings
import FamilyControls
import DeviceActivity
import Combine

@MainActor
class ScreenTimeManager: ObservableObject {
    
    @Published var selection = FamilyActivitySelection()
    
    private let center = DeviceActivityCenter()
    let userDefaultsKey = "ScreenTimeSelection"
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadSelection()
        
        $selection
            .debounce(for: .seconds(1), scheduler: RunLoop.main)
            .sink { [weak self] newSelection in
                self?.saveSelection(selection: newSelection)
            }
            .store(in: &cancellables)
    }
    
    private func loadSelection() {
        if let data = UserDefaults.standard.data(forKey: userDefaultsKey) {
            let decoder = JSONDecoder()
            if let savedSelection = try? decoder.decode(FamilyActivitySelection.self, from: data) {
                selection = savedSelection
                print("保存された選択内容を読み込みました。")
                return
            }
        }
        
        self.selection = FamilyActivitySelection()
        print("保存された設定がないため、空の選択から開始します。")
    }
    
    private func saveSelection(selection: FamilyActivitySelection) {
        let encoder = JSONEncoder()
        if let encoded = try? encoder.encode(selection) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
            print("許可するアプリの選択内容を保存しました。")
        }
    }
    
    func requestAuthorization() async throws {
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }
    
    func startRestriction(durationInMinutes: Int) {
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
        
        // --- ▼▼▼ 修正 ▼▼▼ ---
        // DeviceActivityEventに必須のthreshold引数を追加
        let event = DeviceActivityEvent(
            applications: selection.applicationTokens,
            categories: selection.categoryTokens,
            webDomains: selection.webDomainTokens,
            threshold: DateComponents(second: 1) // 最小のしきい値を設定
        )
        // --- ▲▲▲ 修正 ▲▲▲ ---
        
        do {
            try center.startMonitoring(.main, during: schedule, events: [.activity: event])
            print("ScreenTime監視を開始しました。")
        } catch {
            print("ScreenTime監視の開始に失敗しました: \(error)")
        }
    }
    
    func stopRestriction() {
        center.stopMonitoring()
        
        let store = ManagedSettingsStore()
        store.shield.applications = nil
        store.shield.applicationCategories = nil
        store.shield.webDomains = nil
        
        print("ScreenTime監視を停止しました。")
    }
}

