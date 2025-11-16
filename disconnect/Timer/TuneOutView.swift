import SwiftUI
import FamilyControls

struct TuneOutView: View {
    // MARK: - Properties
    
    @EnvironmentObject private var viewModel: TimerViewModel
    @EnvironmentObject private var screenTimeManager: ScreenTimeManager
    
    @State private var isPickerPresented = false
    
    @State private var selectedHours = 0
    @State private var selectedMinutes = 30
    
    // ★ 追加: 現在の認可状態を保持する
    @State private var isAuthorizationGiven = false

    // MARK: - Body
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            if viewModel.isTimerActive {
                CountdownView(
                    remainingTimeInterval: viewModel.remainingTimeInterval,
                    totalDuration: viewModel.totalDuration,
                    timeString: viewModel.remainingTime,
                    endSessionAction: endSession
                )
                .transition(.opacity.combined(with: .scale))
            } else {
                VStack {
                    Text("TuneOut")
                        .font(.system(size: 40, weight: .black, design: .default))
                        .padding(.top, 40).foregroundColor(.white)
                    
                    Spacer()
                    
                    TimePickerView(selectedHours: $selectedHours, selectedMinutes: $selectedMinutes)
                    
                    // ★ 修正点: アプリ選択ボタンのロジック
                    Button(action: {
                        // 認可が済んでいない場合はリクエストを、
                        // 済んでいる場合はピッカーを直接表示する
                        requestScreenTimeAccess()
                    }) {
                        // ★ 修正点: 認可状態に応じてボタンのテキストを変更（任意）
                        if isAuthorizationGiven {
                            Text("ロックするアプリを変更") // 認可済み
                        } else {
                            Text("ロックするアプリを選択") // 未認可
                        }
                    }
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(10)
                    
                    Spacer()
                    
                    SlideToStartView(onThresholdReached: startSession)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)
                }
                .transition(.opacity)
            }
            
            // ... (トースト表示のVStackは変更なし) ...
            
        }
        .familyActivityPicker(
            isPresented: $isPickerPresented,
            selection: $screenTimeManager.selection
        )
        // ★ 追加: 選択が変更されたらログで確認
        .onChange(of: screenTimeManager.selection) {
            print("Picker selection changed. \(screenTimeManager.selection.applicationTokens.count) apps selected.")
            // 選択が完了したら自動でシートを閉じる
            Task {
                await MainActor.run {
                    isPickerPresented = false
                }
            }
        }
        .onAppear {
            // ★ 修正点: onAppearの処理を変更
            // 画面が表示されたら、まず現在の認可状態を確認する
            checkAuthorizationStatus()
            // タイマーの同期
            viewModel.listenForTimer()
        }
    }
    
    // MARK: - Private Methods
    
    private func startSession() {
        guard selectedHours > 0 || selectedMinutes > 0 else {
            print("set timer error:null or zero")
            return
        }
        
        // ★ 修正点: startSessionから認可リクエストを削除
        Task {
            // try await screenTimeManager.requestAuthorization() // ★ 削除 ★
            
            let totalMinutes = (selectedHours * 60) + selectedMinutes
            viewModel.setTimer(durationInMinutes: totalMinutes)
            screenTimeManager.startRestriction(durationInMinutes: totalMinutes)
        }
    }
    
    private func endSession() {
        screenTimeManager.stopRestriction()
        selectedHours = 0
        selectedMinutes = 30
        viewModel.endTimerEarly()
    }
    
    // MARK: - ★ 追加: 認可処理の関数 ★
    
    /// 1. まず現在の状態を確認する
    private func checkAuthorizationStatus() {
        Task {
            let status = AuthorizationCenter.shared.authorizationStatus
            
            await MainActor.run {
                switch status {
                case .approved:
                    self.isAuthorizationGiven = true
                case .notDetermined:
                    self.isAuthorizationGiven = false
                case .denied:
                    self.isAuthorizationGiven = false
                    print("ScreenTime access denied or in child mode.")
                @unknown default:
                    self.isAuthorizationGiven = false
                }
            }
        }
    }
    
    /// 2. アプリ選択ボタンが押された時の処理
    private func requestScreenTimeAccess() {
        Task {
            // 既に許可されている場合は、ピッカーを表示するだけ
            if isAuthorizationGiven {
                isPickerPresented = true
                return
            }
            
            // 未許可の場合のみ、リクエストを投げる
            do {
                try await screenTimeManager.requestAuthorization()
                
                // 成功したら、状態を更新し、ピッカーを表示する
                await MainActor.run {
                    self.isAuthorizationGiven = true
                    self.isPickerPresented = true
                }
            } catch {
                // 失敗（authorizationConflictなど）
                print("ScreenTimeAPIの認可リクエストに失敗: \(error)")
                await MainActor.run {
                    self.isAuthorizationGiven = false
                }
            }
        }
    }
}

#Preview {
    TuneOutView()
        .environmentObject(TimerViewModel())
        .environmentObject(ScreenTimeManager())
}
