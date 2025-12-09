import SwiftUI
import FamilyControls
import DeviceActivity
import ManagedSettings

// MARK: - UI Components (以前と同じものはそのまま維持)

extension Color {
    static let textMain = Color(red: 226/255, green: 226/255, blue: 226/255)
    static let textSub = Color(red: 161/255, green: 161/255, blue: 170/255)
}

struct ScheduledSessionCard: View {
    let session: ScheduledSession
    let onJoin: () -> Void
    let onCancel: () -> Void
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("RESERVED: \(session.startTimeString)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(Color.indigo.opacity(0.8))
                        .tracking(1)
                    
                    Text(session.title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Duration: \(session.duration) min")
                        .font(.subheadline)
                        .foregroundColor(Color.textSub)
                }
                Spacer()
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .foregroundColor(Color.indigo.opacity(0.6))
                        .font(.system(size: 14, weight: .bold))
                        .padding(8)
                        .background(Color.black.opacity(0.2))
                        .clipShape(Circle())
                }
            }
            Button(action: onJoin) {
                HStack {
                    Image(systemName: "calendar.badge.clock")
                    Text("Join Session & Schedule Lock")
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.indigo)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
        }
        .padding(16)
        .background(Color.indigo.opacity(0.15))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.indigo.opacity(0.5), lineWidth: 1)
        )
        .cornerRadius(16)
    }
}

struct BlockedAppsSection: View {
    @ObservedObject var screenTimeManager: ScreenTimeManager
    let onTapManage: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Blocked Apps")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                Spacer()
                let count = screenTimeManager.selection.applicationTokens.count +
                            screenTimeManager.selection.categoryTokens.count +
                            screenTimeManager.selection.webDomainTokens.count
                Text("\(count) selected")
                    .font(.caption)
                    .foregroundColor(Color.textSub)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if screenTimeManager.selection.applicationTokens.isEmpty &&
                        screenTimeManager.selection.categoryTokens.isEmpty &&
                        screenTimeManager.selection.webDomainTokens.isEmpty {
                        Text("No apps selected")
                            .font(.caption)
                            .foregroundColor(Color.textSub.opacity(0.5))
                            .padding(.vertical, 12)
                            .padding(.leading, 4)
                    } else {
                        ForEach(Array(screenTimeManager.selection.applicationTokens), id: \.self) { token in
                            Label(token)
                                .labelStyle(.iconOnly)
                                .scaleEffect(1.5)
                                .frame(width: 48, height: 48)
                                .background(Color(white: 0.2))
                                .cornerRadius(12)
                        }
                        ForEach(Array(screenTimeManager.selection.categoryTokens), id: \.self) { token in
                            Label(token)
                                .labelStyle(.iconOnly)
                                .scaleEffect(1.5)
                                .frame(width: 48, height: 48)
                                .background(Color(white: 0.2))
                                .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            
            Divider()
                .background(Color.white.opacity(0.1))
                .padding(.horizontal, 16)
            
            Button(action: onTapManage) {
                HStack {
                    Text("Manage Apps")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color.textSub)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14))
                        .foregroundColor(Color.gray)
                }
                .padding(16)
                .contentShape(Rectangle())
            }
        }
        .background(Color(white: 0.11))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}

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
