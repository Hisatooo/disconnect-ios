import SwiftUI
import FirebaseFirestore // ★ インポートを追加

struct Test1View: View { // ★ あなたのView名に読み替えてください
    
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    @State private var testFeedbackMessage = "" // テスト結果表示用（任意）

    // Firestoreからスケジュールを読み込み、OSに登録する関数
    func fetchScheduleAndStartMonitoring() {
        let db = Firestore.firestore()
        
        print("Firestoreからスケジュールを読み込みます...")
        self.testFeedbackMessage = "読み込み中..."
        
        db.collection("config").document("global_schedule").getDocument { (document, error) in
            
            // ★ 修正点 ★
            // Firestoreのコールバックを MainActor で包む
            Task {
                await MainActor.run {
                    
                    // --- 以下、既存のロジックをこの中に入れる ---
                    
                    if let error = error {
                        let errorMessage = "Error getting schedule: \(error.localizedDescription)"
                        print(errorMessage)
                        self.testFeedbackMessage = errorMessage
                        return
                    }
                    
                    guard let document = document, document.exists, let data = document.data() else {
                        let errorMessage = "Schedule document does not exist"
                        print(errorMessage)
                        self.testFeedbackMessage = errorMessage
                        return
                    }
                    
                    guard let startTime = (data["schedule_start_time"] as? Timestamp)?.dateValue(),
                          let endTime = (data["schedule_end_time"] as? Timestamp)?.dateValue() else {
                        let errorMessage = "Failed to parse start/end time from Firestore"
                        print(errorMessage)
                        self.testFeedbackMessage = errorMessage
                        return
                    }
                    
                    print("スケジュール取得成功。OSに登録します。")
                    print("開始時刻: \(startTime)")
                    print("終了時刻: \(endTime)")

                    // ★ エラーが起きていた行
                    self.screenTimeManager.scheduleRestriction(startTime: startTime, endTime: endTime)
                    
                    let successMessage = "スケジュール登録完了！\n開始: \(startTime.formatted(date: .omitted, time: .shortened))"
                    print(successMessage)
                    self.testFeedbackMessage = successMessage
                    
                    // --- ここまで ---
                }
            }
        }
    }
    
    var body: some View {
        VStack {
            // ... (あなたの既存のView) ...
            
            // --- ▼ テスト用のUI ▼ ---
            VStack {
                Text("--- デバッグ用 ---")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                Button("【テスト】スケジュールロック登録") {
                    // Firestoreのダミーデータ（5分後）を読み込む
                    fetchScheduleAndStartMonitoring()
                }
                .padding()
                .background(Color.orange)
                .foregroundColor(.white)
                .cornerRadius(10)
                
                Text(testFeedbackMessage)
                    .font(.caption)
                    .padding(.top, 5)
            }
            .padding()
            // --- ▲ テスト用のUI ▲ ---

            // ... (あなたの既存のView) ...
        }
    }
}
