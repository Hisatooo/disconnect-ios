import Foundation
import SwiftUI
import FirebaseFirestore
import FirebaseAuth
import Combine

// MARK: - Models
struct ScheduledSession: Equatable {
    let duration: Int
    let startTimeString: String // 表示用 (例: "21:00")
    let title: String
    let startDate: Date         // ロック登録用
    let endDate: Date           // ロック登録用
}

@MainActor
class TimerViewModel: ObservableObject {
    private let db = Firestore.firestore()
    private var firestoreListener: ListenerRegistration?
    private var globalScheduleListener: ListenerRegistration?
    private var timerSubscription: AnyCancellable?

    // MARK: - Viewに公開するプロパティ
    @Published var remainingTime: String = "00:00:00"
    @Published var remainingTimeInterval: TimeInterval = 0
    @Published var totalDuration: TimeInterval = 0
    @Published var isTimerActive = false
    
    // 一斉デトックスのスケジュール情報
    @Published var scheduledSession: ScheduledSession?

    // --- トースト表示用のプロパティ ---
    @Published var showToast = false
    @Published var toastMessage = ""
    @Published var isSuccess = false
    
    private var startTime: Date?

    init() {
        listenForTimer()
        listenForGlobalSchedule()
    }

    deinit {
        firestoreListener?.remove()
        globalScheduleListener?.remove()
        timerSubscription?.cancel()
    }

    // MARK: - Firestore: Global Schedule
    
    func listenForGlobalSchedule() {
        print("DEBUG: [GlobalSchedule] Start listening...")
        
        globalScheduleListener = db.collection("config").document("global_schedule")
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor [weak self] in
                    guard let self = self else { return }
                    
                    if let error = error {
                        print("DEBUG: [GlobalSchedule] Error fetching: \(error.localizedDescription)")
                        return
                    }
                    
                    guard let data = snapshot?.data() else {
                        print("DEBUG: [GlobalSchedule] Document is empty or does not exist.")
                        self.scheduledSession = nil
                        return
                    }
                    
                    // 取得した生データを出力
                    print("DEBUG: [GlobalSchedule] Raw Data: \(data)")
                    
                    guard let title = data["title"] as? String,
                          let startTimestamp = data["schedule_start_time"] as? Timestamp,
                          let endTimestamp = data["schedule_end_time"] as? Timestamp else {
                        print("DEBUG: [GlobalSchedule] Missing required fields (title, schedule_start_time, or schedule_end_time).")
                        self.scheduledSession = nil
                        return
                    }
                    
                    let startDate = startTimestamp.dateValue()
                    let endDate = endTimestamp.dateValue()
                    let now = Date()
                    
                    print("DEBUG: [GlobalSchedule] Now: \(now)")
                    print("DEBUG: [GlobalSchedule] Start: \(startDate)")
                    print("DEBUG: [GlobalSchedule] End: \(endDate)")
                    
                    // 1. 終了時刻チェック
                    if endDate < now {
                        print("DEBUG: [GlobalSchedule] Condition Failed: Session has ended. (endDate < now)")
                        self.scheduledSession = nil
                        return
                    }
                    
                    // 2. 通知開始時刻 (notification_time) のチェック
                    if let notificationTimestamp = data["notification_time"] as? Timestamp {
                        let notificationDate = notificationTimestamp.dateValue()
                        print("DEBUG: [GlobalSchedule] Notification Time: \(notificationDate)")
                        
                        if now < notificationDate {
                            print("DEBUG: [GlobalSchedule] Condition Failed: Too early to show notification. (now < notificationDate)")
                            self.scheduledSession = nil
                            return
                        } else {
                            print("DEBUG: [GlobalSchedule] Notification Time Passed. Showing session.")
                        }
                    } else {
                        print("DEBUG: [GlobalSchedule] 'notification_time' field not found. Showing session by default.")
                    }
                    
                    // 所要時間 (分)
                    let duration = Int(endDate.timeIntervalSince(startDate) / 60)
                    
                    // 表示用開始時刻文字列
                    let formatter = DateFormatter()
                    formatter.dateFormat = "HH:mm"
                    formatter.locale = Locale(identifier: "ja_JP")
                    let startTimeString = formatter.string(from: startDate)
                    
                    print("DEBUG: [GlobalSchedule] Session updated successfully: \(title) at \(startTimeString)")
                    
                    // UI更新
                    withAnimation {
                        self.scheduledSession = ScheduledSession(
                            duration: duration,
                            startTimeString: startTimeString,
                            title: title,
                            startDate: startDate,
                            endDate: endDate
                        )
                    }
                }
            }
    }
    
    func cancelScheduledSession() {
        print("DEBUG: [GlobalSchedule] User cancelled scheduled session manually.")
        withAnimation {
            self.scheduledSession = nil
        }
    }
    
    // 追加: スケジュールセッションに参加してタイマーを開始するメソッド
    func joinScheduledSession(session: ScheduledSession) {
        guard let uid = Auth.auth().currentUser?.uid else {
            showToast(message: "ログインしていません", isSuccess: false)
            return
        }
        
        print("DEBUG: [JoinSession] Joining session: \(session.title)")
        
        // Firestoreへの保存
        let data: [String: Any] = [
            "TuneTime": Timestamp(date: session.endDate),
            "startTime": Timestamp(date: session.startDate)
        ]
        
        db.collection("users").document(uid).setData(data, merge: true) { [weak self] error in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                
                if let error = error {
                    print("DEBUG: [JoinSession] Failed to save to Firestore: \(error.localizedDescription)")
                    self.showToast(message: "参加設定に失敗: \(error.localizedDescription)", isSuccess: false)
                } else {
                    print("DEBUG: [JoinSession] Successfully saved to Firestore.")
                    self.showToast(message: "一斉デトックスに参加しました！", isSuccess: true)
                    
                    // ローカルの状態を更新して即座に画面遷移させる
                    self.totalDuration = session.endDate.timeIntervalSince(session.startDate)
                    self.startTime = session.startDate
                    
                    // カウントダウンを開始
                    self.startCountdown(to: session.endDate)
                    
                    // ★ 画面遷移フラグをオン (これでTuneOutViewがタイマー画面に切り替わります)
                    withAnimation {
                        self.isTimerActive = true
                    }
                    
                    // 参加済みなのでスケジュール通知カードは非表示にする
                    self.scheduledSession = nil
                }
            }
        }
    }

    // MARK: - Firestore: Timer Logic

    func listenForTimer() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        firestoreListener = db.collection("users").document(uid)
            .addSnapshotListener { [weak self] snapshot, error in
                Task { @MainActor [weak self] in
                    guard let self = self, let document = snapshot else {
                        print("Error fetching document: \(error?.localizedDescription ?? "unknown")")
                        return
                    }

                    if let endTimeStamp = document.data()?["TuneTime"] as? Timestamp {
                        let endTime = endTimeStamp.dateValue()
                        if let startTimeStamp = document.data()?["startTime"] as? Timestamp {
                            let startTime = startTimeStamp.dateValue()
                            self.startTime = startTime
                            
                            if Date() > endTime {
                                self.stopCountdown()
                            } else {
                                self.totalDuration = endTime.timeIntervalSince(startTime)
                                self.startCountdown(to: endTime)
                            }
                        }
                    } else {
                        self.stopCountdown()
                    }
                }
            }
    }

    func setTimer(durationInMinutes: Int) {
        print("setTimer started")
        guard let uid = Auth.auth().currentUser?.uid else {
            showToast(message: "ログインしていません", isSuccess: false)
            print("no login error from setTimer")
            return
        }

        let durationInSeconds = TimeInterval(durationInMinutes * 60)
        let startTime = Date()
        let endDate = startTime.addingTimeInterval(durationInSeconds)

        self.totalDuration = durationInSeconds
        self.remainingTimeInterval = durationInSeconds
        self.startTime = startTime
        print("setTimer online")

        self.startCountdown(to: endDate)
        self.isTimerActive = true

        let data: [String: Any] = [
            "TuneTime": Timestamp(date: endDate),
            "startTime": Timestamp(date: startTime)
        ]

        db.collection("users").document(uid).setData(data, merge: true) { [weak self] error in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                if let error = error {
                    self.showToast(message: "タイマー設定に失敗: \(error.localizedDescription)", isSuccess: false)
                } else {
                    self.showToast(message: "タイマーを開始しました！", isSuccess: true)
                }
            }
        }
    }

    func endTimerEarly() {
        guard let uid = Auth.auth().currentUser?.uid else {
            showToast(message: "ログインしていません", isSuccess: false)
            return
        }
        
        let now = Date()
        if let startTime = self.startTime {
            let elapsedTime = now.timeIntervalSince(startTime)
            updateUserStats(uid: uid, startTime: startTime, endTime: now, elapsedTime: elapsedTime)
        }
        
        clearTimerFields(uid: uid, message: "タイマーを終了しました")
    }

    // MARK: - カウントダウン処理

    private func startCountdown(to endTime: Date) {
        timerSubscription?.cancel()
        timerSubscription = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] _ in
            self?.updateRemainingTime(endTime: endTime)
        }
    }

    private func stopCountdown() {
        print("countdown stopped")
        timerSubscription?.cancel()
        withAnimation {
            self.isTimerActive = false
            self.remainingTime = "00:00:00"
            self.remainingTimeInterval = 0
            self.totalDuration = 0
            self.startTime = nil
        }
    }

    private func updateRemainingTime(endTime: Date) {
        let now = Date()
        let remainingSeconds = max(0, endTime.timeIntervalSince(now))

        if remainingSeconds > 0 {
            let hours = Int(remainingSeconds) / 3600
            let minutes = Int(remainingSeconds) / 60 % 60
            let seconds = Int(remainingSeconds) % 60

            self.remainingTime = String(format: "%02i:%02i:%02i", hours, minutes, seconds)
            self.remainingTimeInterval = remainingSeconds

            if !self.isTimerActive {
                withAnimation { self.isTimerActive = true }
            }
        } else {
            guard let uid = Auth.auth().currentUser?.uid, let startTime = self.startTime else {
                stopCountdown()
                return
            }
            let elapsedTime = self.totalDuration
            updateUserStats(uid: uid, startTime: startTime, endTime: endTime, elapsedTime: elapsedTime)
            clearTimerFields(uid: uid, message: "タイマーが完了しました！")
            
            stopCountdown()
        }
    }
    
    private func updateUserStats(uid: String, startTime: Date, endTime: Date, elapsedTime: TimeInterval) {
            // ログ用データ (秒単位の正確な時間を残すため、ここはこのままでもOKですが、必要なら分に直しても良いです)
            let timerLogData: [String: Any] = [
                "userId": uid,
                "start": Timestamp(date: startTime),
                "end": Timestamp(date: endTime),
                "duration_sec": elapsedTime // 秒数も念のためログに残すと分析に役立ちます
            ]
            db.collection("timers").addDocument(data: timerLogData)

            let userRef = db.collection("users").document(uid)
            db.runTransaction { (transaction, errorPointer) -> Any? in
                let userDocument: DocumentSnapshot
                do {
                    try userDocument = transaction.getDocument(userRef)
                } catch let fetchError as NSError {
                    errorPointer?.pointee = fetchError
                    return nil
                }

                // ▼▼▼ 変更点: Int (分単位) として取得 ▼▼▼
                let sumAll = userDocument.data()?["sum_all"] as? Int ?? 0
                var sumWeek = userDocument.data()?["sum_week"] as? Int ?? 0
                let longest = userDocument.data()?["longest"] as? Int ?? 0
                let lastUpdated = (userDocument.data()?["lastUpdated"] as? Timestamp)?.dateValue()

                // ▼▼▼ 変更点: 秒 -> 分 への変換 (切り捨て) ▼▼▼
                // 例: 1分30秒 (90秒) -> 1分
                let elapsedMinutes = Int(elapsedTime / 60)
                
                // 0分(1分未満)だった場合、記録しないなら return nil しても良いですが、
                // ここでは0分として加算処理を続けます (実質変化なし)

                let calendar = Calendar.current
                let today = Date()
                
                // 週替わりの判定
                if let lastUpdateDate = lastUpdated, !calendar.isDate(lastUpdateDate, equalTo: today, toGranularity: .weekOfYear) {
                    sumWeek = 0
                }
                
                // ▼▼▼ 変更点: Int (分単位) での計算 ▼▼▼
                let newSumAll = sumAll + elapsedMinutes
                let newSumWeek = sumWeek + elapsedMinutes
                let newLongest = max(longest, elapsedMinutes)
                
                // last_tunetime (4桁の文字列 "0130" 形式) の生成
                // ここでは「今回の時間(分)」を HHmm 形式の文字列にする例です
                // 例: 90分 -> 1時間30分 -> "0130"
                let hours = elapsedMinutes / 60
                let minutes = elapsedMinutes % 60
                let lastTuneTimeString = String(format: "%02d%02d", hours, minutes)

                // ▼▼▼ 保存データの作成 ▼▼▼
                transaction.updateData([
                    "sum_all": newSumAll,       // Int (分)
                    "sum_week": newSumWeek,     // Int (分)
                    "longest": newLongest,      // Int (分)
                    "last_tunetime": lastTuneTimeString, // String ("HHmm")
                    "lastUpdated": Timestamp(date: today)
                ], forDocument: userRef)

                return nil
            } completion: { [weak self] (object, error) in
                Task { @MainActor [weak self] in
                    guard let self = self else { return }
                    if let error = error {
                        print("Transaction failed: \(error)")
                        self.showToast(message: "統計の更新に失敗", isSuccess: false)
                    } else {
                        print("Transaction successfully committed! Added \(Int(elapsedTime / 60)) minutes.")
                    }
                }
            }
        }
    
    private func clearTimerFields(uid: String, message: String) {
        db.collection("users").document(uid).updateData([
            "TuneTime": FieldValue.delete(),
            "startTime": FieldValue.delete()
        ]) { [weak self] error in
            Task { @MainActor [weak self] in
                guard let self = self else { return }
                if let error = error {
                    self.showToast(message: "タイマー終了処理に失敗: \(error.localizedDescription)", isSuccess: false)
                } else {
                    self.showToast(message: message, isSuccess: true)
                }
            }
        }
    }

    private func showToast(message: String, isSuccess: Bool) {
        self.toastMessage = message
        self.isSuccess = isSuccess
        self.showToast = true
    }
}
