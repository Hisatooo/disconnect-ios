import SwiftUI
import FamilyControls

struct TuneOutView: View {
    // MARK: - Properties
    
    @Binding var isSessionActive: Bool
    @StateObject private var viewModel = TimerViewModel()
    
    // --- ▼▼▼ 追記 ▼▼▼ ---
    // ScreenTimeAPIを管理するクラスのインスタンスを生成
    @StateObject private var screenTimeManager = ScreenTimeManager()
    // FamilyActivityPicker（アプリ選択画面）の表示状態を管理
    @State private var isPickerPresented = false
    // --- ▲▲▲ 追記 ▲▲▲ ---
    
    @State private var selectedHours = 0
    @State private var selectedMinutes = 30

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
                    
                    // --- ▼▼▼ 追記 ▼▼▼ ---
                    // アプリ選択ボタン
                    Button(action: {
                        isPickerPresented = true
                    }) {
                        Text("除外するアプリを選択")
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                    }
                    // --- ▲▲▲ 追記 ▲▲▲ ---
                    
                    Spacer()
                    
                    SlideToStartView(onThresholdReached: startSession)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 100)
                }
                .transition(.opacity)
            }
            
            // ... (トースト表示のVStackは変更なし) ...
            
        }
        // --- ▼▼▼ 追記 ▼▼▼ ---
        // isPickerPresentedがtrueになったら、アプリ選択画面をシートとして表示
        .familyActivityPicker(
            isPresented: $isPickerPresented,
            selection: $screenTimeManager.selection
        )
        // --- ▲▲▲ 追記 ▲▲▲ ---
        .onChange(of: viewModel.isTimerActive) {
            withAnimation {
                isSessionActive = viewModel.isTimerActive
            }
        }
        .onAppear {
            viewModel.listenForTimer()
        }
    }
    
    // MARK: - Private Methods
    
    private func startSession() {
        guard selectedHours > 0 || selectedMinutes > 0 else {
            print("set timer error:null or zero")
            return
        }
        
        // --- ▼▼▼ 修正 ▼▼▼ ---
        // ScreenTimeAPIの利用許可をリクエスト
        Task {
            do {
                try await screenTimeManager.requestAuthorization()
            } catch {
                // エラーハンドリング (例: アラートを表示)
                print("ScreenTimeAPIの認可リクエストに失敗: \(error)")
                return
            }
            
            // 許可が得られたら、タイマーとロックを開始
            let totalMinutes = (selectedHours * 60) + selectedMinutes
            viewModel.setTimer(durationInMinutes: totalMinutes)
            screenTimeManager.startRestriction(durationInMinutes: totalMinutes)
        }
        // --- ▲▲▲ 修正 ▲▲▲ ---
        
        withAnimation {
            isSessionActive = true
        }
    }
    
    private func endSession() {
        // --- ▼▼▼ 追記 ▼▼▼ ---
        // ロックを解除
        screenTimeManager.stopRestriction()
        // --- ▲▲▲ 追記 ▲▲▲ ---
        
        withAnimation {
            isSessionActive = false
            viewModel.isTimerActive = false
        }
        
        selectedHours = 0
        selectedMinutes = 30
        
        viewModel.endTimerEarly()
    }
}

#Preview {
    TuneOutView(isSessionActive: .constant(false))
}
