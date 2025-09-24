// TuneOutView.swift

import SwiftUI
import FamilyControls

struct TuneOutView: View {
    // MARK: - Properties
    
    // isSessionActiveはViewModelの状態と重複するため不要になります
    // @Binding var isSessionActive: Bool
    
    // @StateObjectから@EnvironmentObjectに変更
    @EnvironmentObject private var viewModel: TimerViewModel
    @EnvironmentObject private var screenTimeManager: ScreenTimeManager
    
    // isPickerPresentedはビュー固有の状態なので@StateのままでOK
    @State private var isPickerPresented = false
    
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
                    
                    Button(action: {
                        isPickerPresented = true
                    }) {
                        Text("除外するアプリを選択")
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                    }
                    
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
        // onChangeと.onAppearはViewModelが永続化されるため、
        // 挙動によっては不要になるか、ロジックの見直しが必要です。
        // 今回のケースではonAppearはViewModelのinitで実行されるため、そのままで問題ありません。
        // .onChange(of: viewModel.isTimerActive) { ... } は不要になります。
        .onAppear {
            // viewModelが環境オブジェクトになったので、リスナーの登録は
            // アプリ起動時に一度だけ行われるようになり、より効率的です。
            // 複数の画面でlistenForTimer()を呼んでも問題ない設計になっていますが、
            // onAppearに書くことで画面表示時に確実にデータが同期されます。
            viewModel.listenForTimer()
        }
    }
    
    // MARK: - Private Methods
    
    private func startSession() {
        guard selectedHours > 0 || selectedMinutes > 0 else {
            print("set timer error:null or zero")
            return
        }
        
        Task {
            do {
                try await screenTimeManager.requestAuthorization()
            } catch {
                print("ScreenTimeAPIの認可リクエストに失敗: \(error)")
                return
            }
            
            let totalMinutes = (selectedHours * 60) + selectedMinutes
            viewModel.setTimer(durationInMinutes: totalMinutes)
            screenTimeManager.startRestriction(durationInMinutes: totalMinutes)
        }
        
        // isSessionActiveへの代入は不要になります
        // withAnimation {
        //     isSessionActive = true
        // }
    }
    
    private func endSession() {
        screenTimeManager.stopRestriction()
        
        // isSessionActiveとviewModel.isTimerActiveへの代入は
        // viewModel.endTimerEarly()内のロジックに任せるため不要です
        // withAnimation {
        //     isSessionActive = false
        //     viewModel.isTimerActive = false
        // }
        
        selectedHours = 0
        selectedMinutes = 30
        
        viewModel.endTimerEarly()
    }
}
