import Foundation
import SwiftUI
import FirebaseFirestore
import FirebaseAuth
import Combine

@MainActor
class TimerViewModel: ObservableObject {
    private let db = Firestore.firestore()
    private var firestoreListener: ListenerRegistration?
    private var timerSubscription: AnyCancellable?

    // MARK: - Viewに公開するプロパティ
    @Published var remainingTime: String = "00:00:00"
    @Published var remainingTimeInterval: TimeInterval = 0
    @Published var totalDuration: TimeInterval = 0
    @Published var isTimerActive = false

    // --- トースト表示用のプロパティ ---
    @Published var showToast = false
    @Published var toastMessage = ""
    @Published var isSuccess = false
    
    private var startTime: Date?

    init() {
        listenForTimer()
    }

    deinit {
        firestoreListener?.remove()
        timerSubscription?.cancel()
    }

    // MARK: - Firestoreとの通信

    func listenForTimer() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        firestoreListener = db.collection("users").document(uid)
            .addSnapshotListener { [weak self] snapshot, error in
                // 【修正点】addSnapshotListenerの内部もUI更新なのでMainActorで実行
                Task {
                    await MainActor.run {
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

        db.collection("users").document(uid).setData(data, merge: true) { error in
            Task {
                await MainActor.run {
                    if let error = error {
                        self.showToast(message: "タイマー設定に失敗: \(error.localizedDescription)", isSuccess: false)
                    } else {
                        self.showToast(message: "タイマーを開始しました！", isSuccess: true)
                    }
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
        let timerLogData: [String: Any] = [
            "userId": uid,
            "start": Timestamp(date: startTime),
            "end": Timestamp(date: endTime)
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

            let sumAll = userDocument.data()?["sum_all"] as? TimeInterval ?? 0
            var sumWeek = userDocument.data()?["sum_week"] as? TimeInterval ?? 0
            let longest = userDocument.data()?["longest"] as? TimeInterval ?? 0
            let lastUpdated = (userDocument.data()?["lastUpdated"] as? Timestamp)?.dateValue()

            let calendar = Calendar.current
            let today = Date()
            if let lastUpdateDate = lastUpdated, !calendar.isDate(lastUpdateDate, inSameWeekAs: today) {
                sumWeek = 0
            }
            
            let newSumAll = sumAll + elapsedTime
            let newSumWeek = sumWeek + elapsedTime
            let newLongest = max(longest, elapsedTime)
            
            transaction.updateData([
                "sum_all": newSumAll,
                "sum_week": newSumWeek,
                "longest": newLongest,
                "lastUpdated": Timestamp(date: today)
            ], forDocument: userRef)

            return nil
        } completion: { (object, error) in
            Task {
                await MainActor.run {
                    if let error = error {
                        print("Transaction failed: \(error)")
                        self.showToast(message: "統計の更新に失敗", isSuccess: false)
                    } else {
                        print("Transaction successfully committed!")
                    }
                }
            }
        }
    }
    
    private func clearTimerFields(uid: String, message: String) {
        db.collection("users").document(uid).updateData([
            "TuneTime": FieldValue.delete(),
            "startTime": FieldValue.delete()
        ]) { error in
            Task {
                await MainActor.run {
                    if let error = error {
                        self.showToast(message: "タイマー終了処理に失敗: \(error.localizedDescription)", isSuccess: false)
                    } else {
                        self.showToast(message: message, isSuccess: true)
                    }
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

extension Calendar {
    func isDate(_ date1: Date, inSameWeekAs date2: Date) -> Bool {
        return self.component(.weekOfYear, from: date1) == self.component(.weekOfYear, from: date2) &&
                self.component(.yearForWeekOfYear, from: date1) == self.component(.yearForWeekOfYear, from: date2)
    }
}
