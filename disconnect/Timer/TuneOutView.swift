import SwiftUI
import FamilyControls
import DeviceActivity
import ManagedSettings

// MARK: - Main View

struct TuneOutView: View {
    // MARK: - Properties
    
    @EnvironmentObject private var viewModel: TimerViewModel
    @EnvironmentObject private var screenTimeManager: ScreenTimeManager
    
    @State private var isPickerPresented = false
    @State private var selectedHours = 0
    @State private var selectedMinutes = 30
    @State private var isAuthorizationGiven = false
    
    // シェイクアニメーション用の状態変数
    @State private var shakeAttempts: Int = 0

    // MARK: - Body
    
    var body: some View {
        ZStack {
            // 背景色 (True Black)
            Color.black.edgesIgnoringSafeArea(.all)
            
            if viewModel.isTimerActive {
                // タイマー動作中はカウントダウン表示
                CountdownView(
                    remainingTimeInterval: viewModel.remainingTimeInterval,
                    totalDuration: viewModel.totalDuration,
                    timeString: viewModel.remainingTime,
                    endSessionAction: endSession
                )
                .transition(.opacity.combined(with: .scale))
                
            } else {
                // 設定画面
                VStack(spacing: 0) {
                    
                    // 1. タイトル
                    Text("(DIS)CONNECT")
                        .font(.system(size: 32, weight: .black, design: .default))
                        .foregroundColor(.white)
                        .padding(.top, 20)
                        .padding(.bottom, 10)
                    
                    // スクロールビュー開始
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 24) {
                            
                            // 2. 予約セッションカード
                            if let session = viewModel.scheduledSession {
                                ScheduledSessionCard(
                                    session: session,
                                    onJoin: {
                                        screenTimeManager.scheduleRestriction(startTime: session.startDate, endTime: session.endDate)
                                        viewModel.joinScheduledSession(session: session)
                                    },
                                    onCancel: {
                                        viewModel.cancelScheduledSession()
                                    }
                                )
                                .padding(.horizontal, 16)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                            }
                            
                            // 3. ロックするアプリの選択セクション
                            BlockedAppsSection(
                                screenTimeManager: screenTimeManager,
                                onTapManage: {
                                    requestScreenTimeAccess()
                                }
                            )
                            .padding(.horizontal, 16)
                            
                            // 4. タイムピッカーエリア
                            // ※TimePickerView内部は最新の修正（CustomPickerView使用）が反映されている前提です
                            TimePickerView(selectedHours: $selectedHours, selectedMinutes: $selectedMinutes)
                                .padding(.horizontal, 16)
                                .padding(.top, 20)
                            
                            // 5. スライドボタン
                            SlideToStartView(onThresholdReached: startSession)
                                .padding(.horizontal, 20)
                                .padding(.top, 20)
                                .padding(.bottom, 120)
                                // シェイクエフェクト適用
                                .modifier(ShakeEffect(animatableData: CGFloat(shakeAttempts)))
                                .animation(.default, value: shakeAttempts)
                        }
                    }
                }
            }
            
            // Toast表示
            if viewModel.showToast {
                VStack {
                    Spacer()
                    Text(viewModel.toastMessage)
                        .font(.subheadline)
                        .padding()
                        .background(viewModel.isSuccess ? Color.green.opacity(0.8) : Color.red.opacity(0.8))
                        .foregroundColor(.white)
                        .cornerRadius(25)
                        .padding(.bottom, 50)
                }
                .transition(.opacity)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        withAnimation {
                            viewModel.showToast = false
                        }
                    }
                }
            }
        }
        // FamilyActivityPicker
        .familyActivityPicker(
            isPresented: $isPickerPresented,
            selection: $screenTimeManager.selection
        )
        .onChange(of: screenTimeManager.selection) { _, newSelection in
            print("Picker selection changed. \(newSelection.applicationTokens.count) apps selected.")
            Task {
                await MainActor.run {
                    isPickerPresented = false
                }
            }
        }
        .onAppear {
            checkAuthorizationStatus()
            viewModel.listenForTimer()
        }
    }
    
    // MARK: - Private Methods
    
    private func startSession() {
        // バリデーション: 0時間0分の場合は開始しない
        if selectedHours == 0 && selectedMinutes == 0 {
            // シェイクアニメーション発火
            withAnimation(.default) {
                shakeAttempts += 1
            }
            
            // 触覚フィードバック (Error)
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
            
            print("Start blocked: 00:00 selected")
            return
        }
        
        // 正常時の処理
        Task {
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
    
    private func checkAuthorizationStatus() {
        Task {
            let status = AuthorizationCenter.shared.authorizationStatus
            await MainActor.run {
                switch status {
                case .approved:
                    self.isAuthorizationGiven = true
                case .notDetermined, .denied:
                    self.isAuthorizationGiven = false
                @unknown default:
                    self.isAuthorizationGiven = false
                }
            }
        }
    }
    
    private func requestScreenTimeAccess() {
        Task {
            if isAuthorizationGiven {
                await MainActor.run { isPickerPresented = true }
                return
            }
            
            do {
                try await screenTimeManager.requestAuthorization()
                await MainActor.run {
                    self.isAuthorizationGiven = true
                    self.isPickerPresented = true
                }
            } catch {
                print("Authorization failed: \(error)")
                await MainActor.run { self.isAuthorizationGiven = false }
            }
        }
    }
}

// プレビュー用
#Preview {
    TuneOutView()
        .environmentObject(TimerViewModel())
        .environmentObject(ScreenTimeManager())
}
