import SwiftUI
import FamilyControls
import DeviceActivity
import ManagedSettings

// MARK: - UI Components

/// アプリで使用するカスタムカラーの定義
extension Color {
    // FriendsView側で定義されている場合は重複するためコメントアウトまたは削除
    // static let cardBackground = Color(red: 28/255, green: 28/255, blue: 30/255)
    
    // FriendsViewで定義されていない色のみ定義
    static let textMain = Color(red: 226/255, green: 226/255, blue: 226/255)
    static let textSub = Color(red: 161/255, green: 161/255, blue: 170/255) // gray-400
}

/// 予約済みセッションを表示するカード
struct ScheduledSessionCard: View {
    // TimerViewModel側で定義されたScheduledSessionを使用
    let session: ScheduledSession
    let onJoin: () -> Void      // 参加ボタンのアクション
    let onCancel: () -> Void    // 閉じるボタンのアクション
    
    var body: some View {
        VStack(spacing: 12) {
            // 上段: 情報と閉じるボタン
            HStack {
                // テキスト情報
                VStack(alignment: .leading, spacing: 4) {
                    Text("RESERVED: \(session.startTimeString)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(Color.indigo.opacity(0.8))
                        .tracking(1) // letter-spacing
                    
                    Text(session.title)
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Duration: \(session.duration) min")
                        .font(.subheadline)
                        .foregroundColor(Color.textSub)
                }
                
                Spacer()
                
                // 閉じるボタン
                Button(action: onCancel) {
                    Image(systemName: "xmark")
                        .foregroundColor(Color.indigo.opacity(0.6))
                        .font(.system(size: 14, weight: .bold))
                        .padding(8)
                        .background(Color.black.opacity(0.2))
                        .clipShape(Circle())
                }
            }
            
            // 下段: 参加ボタン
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
                .stroke(Color.indigo.opacity(0.5), lineWidth: 1) // border-indigo-500/50
        )
        .cornerRadius(16)
    }
}

/// アプリ選択セクション（横スクロール表示対応）
struct BlockedAppsSection: View {
    @ObservedObject var screenTimeManager: ScreenTimeManager
    let onTapManage: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            // ヘッダー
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
            
            // アイコンリスト（横スクロール）
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    // 何も選択されていない場合のプレースホルダー
                    if screenTimeManager.selection.applicationTokens.isEmpty &&
                        screenTimeManager.selection.categoryTokens.isEmpty &&
                        screenTimeManager.selection.webDomainTokens.isEmpty {
                        
                        Text("No apps selected")
                            .font(.caption)
                            .foregroundColor(Color.textSub.opacity(0.5))
                            .padding(.vertical, 12)
                            .padding(.leading, 4)
                    } else {
                        // 選択されたアプリのアイコンを表示
                        ForEach(Array(screenTimeManager.selection.applicationTokens), id: \.self) { token in
                            Label(token)
                                .labelStyle(.iconOnly) // アイコンのみ表示
                                .scaleEffect(1.5) // サイズ調整
                                .frame(width: 48, height: 48)
                                .background(Color(white: 0.2))
                                .cornerRadius(12)
                        }
                        // カテゴリのアイコン（あれば）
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
            
            // Manage Apps ボタン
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
                .contentShape(Rectangle()) // タップ領域を広げる
            }
        }
        .background(Color(white: 0.11)) // cardBackgroundの代替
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
                        // 全ての要素をこのVStackにまとめる
                        VStack(spacing: 24) {
                            
                            // 2. 予約セッションカード
                            if let session = viewModel.scheduledSession {
                                ScheduledSessionCard(
                                    session: session,
                                    onJoin: {
                                        // 1. スクリーンタイムのロック予約 (OS側)
                                        screenTimeManager.scheduleRestriction(startTime: session.startDate, endTime: session.endDate)
                                        
                                        // 2. タイマー画面への遷移とFirestore保存 (アプリ側)
                                        // ★ ここでViewModelに追加したメソッドを呼び出します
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
                            ZStack {
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(Color(white: 0.11).opacity(0.5))
                                    .frame(height: 120)
                                
                                TimePickerView(selectedHours: $selectedHours, selectedMinutes: $selectedMinutes)
                                    .frame(height: 200)
                            }
                            .padding(.horizontal, 16)
                            .padding(.top, 20)
                            
                            // 5. スライドボタン (他の要素と同じスタック内に配置)
                            SlideToStartView(onThresholdReached: startSession)
                                .padding(.horizontal, 20)
                                .padding(.top, 20)
                                .padding(.bottom, 120) // スクロール最下部の余白
                            
                        }
                    }
                }
            }
            
            // ViewModelのToast表示用Bindingがある場合はここにOverlayなどを追加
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
        // iOS 17以降の構文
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
        guard selectedHours > 0 || selectedMinutes > 0 else {
            print("set timer error: null or zero")
            return
        }
        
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
