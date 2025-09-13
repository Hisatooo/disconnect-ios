//
//  TimerViewModel.swift
//  disconnect
//
//  Created by 牛嶋　叶志朗 on 2025/09/02.
//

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
    @Published var remainingTime: String = "00:00:00" // 表示用のフォーマット済み時間
    @Published var remainingTimeInterval: TimeInterval = 0 // プログレスリング計算用の残り秒数
    @Published var totalDuration: TimeInterval = 0 // プログレスリング計算用の総時間
    @Published var isTimerActive = false
    
    // --- トースト表示用のプロパティ ---
    @Published var showToast = false
    @Published var toastMessage = ""
    @Published var isSuccess = false
    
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
                guard let self = self, let document = snapshot else {
                    print("Error fetching document: \(error?.localizedDescription ?? "unknown")")
                    return
                }

                if let endTimeStamp = document.data()?["TuneTime"] as? Timestamp {
                    let endTime = endTimeStamp.dateValue()
                    // Firestoreから開始時間も取得する（totalDurationの計算に必要）
                    let startTimeStamp = document.data()?["startTime"] as? Timestamp
                    
                    // 現在時刻が終了時刻を過ぎていたらタイマーを停止
                    if Date() > endTime {
                        self.stopCountdown()
                    } else {
                        // totalDurationを再計算
                        if let startTime = startTimeStamp?.dateValue() {
                            self.totalDuration = endTime.timeIntervalSince(startTime)
                        }
                        self.startCountdown(to: endTime)
                    }
                } else {
                    self.stopCountdown()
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
        
        // 1. ViewModelのプロパティを即座に更新する
        self.totalDuration = durationInSeconds
        self.remainingTimeInterval = durationInSeconds
        print("setTimer online")

        // 2. カウントダウンを即座に開始する
        self.startCountdown(to: endDate)
        
        self.isTimerActive = true
        
        // 開始時間も保存する
        let data: [String: Any] = [
            "TuneTime": Timestamp(date: endDate),
            "startTime": Timestamp(date: startTime)
        ]
        
        db.collection("users").document(uid).setData(data, merge: true) { error in
            if error != nil {
                self.showToast(message: "タイマー設定に失敗", isSuccess: false)
            } else {
                self.showToast(message: "タイマーを開始しました！", isSuccess: true)
            }
        }
    }
    
    func endTimerEarly() {
        guard let uid = Auth.auth().currentUser?.uid else {
            showToast(message: "ログインしていません", isSuccess: false)
            return
        }
        
        // TuneTimeフィールドを削除してタイマーを終了させる
        db.collection("users").document(uid).updateData(["TuneTime": FieldValue.delete(), "startTime": FieldValue.delete()]) { error in
             if error != nil {
                self.showToast(message: "タイマーの終了に失敗", isSuccess: false)
            } else {
                self.showToast(message: "タイマーを終了しました", isSuccess: true)
            }
        }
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
        }
    }
    
    private func updateRemainingTime(endTime: Date) {
        let now = Date()
        let remainingSeconds = max(0, endTime.timeIntervalSince(now))
        
        if remainingSeconds > 0 {
            // hh:mm:ss 形式にフォーマット
            let hours = Int(remainingSeconds) / 3600
            let minutes = Int(remainingSeconds) / 60 % 60
            let seconds = Int(remainingSeconds) % 60
            
            self.remainingTime = String(format: "%02i:%02i:%02i", hours, minutes, seconds)
            self.remainingTimeInterval = remainingSeconds // 秒数も更新
            
            if !self.isTimerActive {
                withAnimation { self.isTimerActive = true }
            }
        } else {
            stopCountdown()
        }
    }
    
    private func showToast(message: String, isSuccess: Bool) {
        self.toastMessage = message
        self.isSuccess = isSuccess
        self.showToast = true
    }
}
