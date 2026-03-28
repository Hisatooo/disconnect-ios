import SwiftUI
import FamilyControls
import DeviceActivity
import ManagedSettings

// MARK: - Main View

struct DisconnectView: View {
    // MARK: - Properties
    
    @EnvironmentObject private var viewModel: TimerViewModel
    @EnvironmentObject private var screenTimeManager: ScreenTimeManager
    
    @State private var isPickerPresented = false
    @State private var selectedHours = 0
    @State private var selectedMinutes = 30
    @State private var isAuthorizationGiven = false
    
    // シェイクアニメーション用の状態変数
    @State private var shakeAttempts: Int = 0

    // セッション後画面
    @State private var showPostSession = false
    @State private var sessionDuration: TimeInterval = 0
    @State private var sessionCompleted = false
    @State private var sessionStartDate: Date? = nil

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
                                    isJoined: viewModel.isUserScheduled,
                                    onAction: {
                                        // ★修正: 念の為 View側でも時間チェック (ダブルチェック)
                                        // 終了時刻を過ぎていたら、処理を中断して何もしない
                                        if Date() > session.endDate { return }
                                        
                                        if viewModel.isUserScheduled {
                                            // キャンセル処理
                                            viewModel.cancelScheduledSession()
                                            screenTimeManager.stopRestriction()
                                        } else {
                                            // 参加処理
                                            screenTimeManager.scheduleRestriction(
                                                startTime: session.startDate,
                                                endTime: session.endDate
                                            )
                                            viewModel.joinScheduledSession(session: session)
                                        }
                                    },
                                    onDismiss: {
                                        withAnimation {
                                            viewModel.scheduledSession = nil
                                        }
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
                            TimePickerView(selectedHours: $selectedHours, selectedMinutes: $selectedMinutes)
                                .padding(.horizontal, 16)
                                .padding(.top, 20)
                            
                            // 5. スライドボタン
                            SlideToStartView(onThresholdReached: startSession)
                                .padding(.horizontal, 20)
                                .padding(.top, 20)
                                .padding(.bottom, 120)
                                .modifier(ShakeEffect(animatableData: CGFloat(shakeAttempts)))
                                .animation(.default, value: shakeAttempts)
                        }
                    }
                }
            }
            
            // ▼▼▼ トースト表示位置の修正 (上部に表示) ▼▼▼
            if viewModel.showToast {
                VStack {
                    // Spacerを下に配置することで、メッセージを上に固定します
                    Text(viewModel.toastMessage)
                        .font(.subheadline)
                        .padding()
                        .background(viewModel.isSuccess ? Color.green.opacity(0.8) : Color.red.opacity(0.8))
                        .foregroundColor(.white)
                        .cornerRadius(25)
                        .padding(.top, 60) // 画面上部からの余白 (セーフエリア考慮)
                        .shadow(radius: 5)
                    
                    Spacer() // 下を空けることで上に押し上げる
                }
                .transition(.opacity)
                .zIndex(10) // 最前面に表示
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        withAnimation {
                            viewModel.showToast = false
                        }
                    }
                }
            }
            // ▲▲▲ 修正完了 ▲▲▲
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
        .onChange(of: viewModel.isTimerActive) { _, isActive in
            guard !isActive, !showPostSession, sessionStartDate != nil else { return }
            sessionDuration = viewModel.totalDuration
            sessionCompleted = true
            sessionStartDate = nil
            withAnimation { showPostSession = true }
        }
        .fullScreenCover(isPresented: $showPostSession) {
            PostSessionView(
                duration: sessionDuration,
                completed: sessionCompleted,
                onDismiss: { showPostSession = false }
            )
        }
    }
    
    // MARK: - Private Methods
    
    private func startSession() {
        if selectedHours == 0 && selectedMinutes == 0 {
            withAnimation(.default) {
                shakeAttempts += 1
            }
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
            print("Start blocked: 00:00 selected")
            return
        }
        
        sessionStartDate = Date()
        Task {
            let totalMinutes = (selectedHours * 60) + selectedMinutes
            viewModel.setTimer(durationInMinutes: totalMinutes)
            screenTimeManager.startRestriction(durationInMinutes: totalMinutes)
        }
    }
    
    private func endSession() {
        guard !showPostSession else { return }
        let elapsed = sessionStartDate.map { Date().timeIntervalSince($0) } ?? (viewModel.totalDuration - viewModel.remainingTimeInterval)
        sessionDuration = min(elapsed, viewModel.totalDuration)
        sessionCompleted = false
        sessionStartDate = nil
        screenTimeManager.stopRestriction()
        selectedHours = 0
        selectedMinutes = 30
        viewModel.endTimerEarly()
        showPostSession = true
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

#Preview("カード表示あり") {
    // 1. ViewModelのインスタンスを作成
    let mockViewModel = TimerViewModel()
    
    // 2. ダミーのセッションデータを入れる
    mockViewModel.scheduledSession = ScheduledSession(
        duration: 120,
        startTimeString: "21:00",
        title: "プレビュー用セッション",
        startDate: Date().addingTimeInterval(3600), // 1時間後
        endDate: Date().addingTimeInterval(7200)    // 2時間後
    )
    
    // 3. Viewに渡す
    return DisconnectView()
        .environmentObject(mockViewModel)
        .environmentObject(ScreenTimeManager())
}
