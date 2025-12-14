import SwiftUI

struct CreateProfileView: View {
    // 親Viewから渡されたAuthViewModelを受け取る
    @EnvironmentObject var authViewModel: AuthViewModel
    
    // UIの入力とバインドするState変数
    @State private var displayName: String = ""
    @State private var age: String = ""
    
    // --- ▼▼▼ コメントアウト（国関連） ▼▼▼ ---
    // @State private var country: String = "America" // 国ピッカーの初期選択値
    // --- ▲▲▲ コメントアウト（国関連） ▲▲▲ ---
    
    @State private var isLoading = false
    
    // 年齢入力のバリデーションエラーメッセージを保持する変数
    @State private var ageValidationError: String? = nil
    
    // --- ▼▼▼ コメントアウト（国関連） ▼▼▼ ---
    // 国の選択肢
    // private let countries = ["America", "England"]
    // --- ▲▲▲ コメントアウト（国関連） ▲▲▲ ---
    
    // フォームが有効かどうかを判定するプロパティ
    private var isFormValid: Bool {
        !displayName.isEmpty && ageValidationError == nil
    }
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            ScrollView { // コンテンツが増えてもスクロールできるように変更
                VStack(spacing: 20) {
                    Text("プロフィールを作成")
                        .font(.largeTitle).bold()
                        .foregroundColor(.white)
                    
                    Text("最後のステップです！")
                        .foregroundColor(.gray)
                    
                    // --- 入力フォーム全体 ---
                    VStack(spacing: 25) {
                        
                        // --- 表示名 ---
                        VStack(alignment: .leading) {
                            Text("名前")
                                .foregroundColor(.white)
                                .font(.headline)
                            TextField("表示名", text: $displayName)
                                .textContentType(.name)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(10)
                                .foregroundColor(.white)
                        }
                        
                        // --- 年齢 ---
                        VStack(alignment: .leading) {
                            Text("年齢")
                                .foregroundColor(.white)
                                .font(.headline)
                            TextField("年齢", text: $age)
                                .keyboardType(.numberPad)
                                .padding()
                                .background(Color.gray.opacity(0.2))
                                .cornerRadius(10)
                                .foregroundColor(.white)
                                .onChange(of: age) {
                                    validateAge() // 入力が変わるたびに検証
                                }
                            
                            // エラーメッセージがある場合のみ表示
                            if let errorMessage = ageValidationError {
                                Text(errorMessage)
                                    .foregroundColor(.red)
                                    .font(.caption)
                            }
                        }
                        
                        // --- ▼▼▼ コメントアウト（国関連） ▼▼▼ ---
                        // --- 国 ---
                        /*
                        VStack(alignment: .leading) {
                            Text("国")
                                .foregroundColor(.white)
                                .font(.headline)
                            
                            Picker("国を選択", selection: $country) {
                                ForEach(countries, id: \.self) { countryName in
                                    Text(countryName).tag(countryName)
                                }
                            }
                            .pickerStyle(.menu) // ドロップダウンメニュー形式
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(10)
                            .accentColor(.white) // ピッカーの矢印などの色
                        }
                        */
                        // --- ▲▲▲ コメントアウト（国関連） ▲▲▲ ---
                        
                    }
                    .padding(.horizontal)
                    
                    
                    // --- 保存ボタン ---
                    Button(action: saveProfile) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("保存して始める")
                                .bold()
                                .foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isFormValid ? Color.blue : Color.gray) // フォームが無効なら灰色に
                    .cornerRadius(10)
                    .padding(.horizontal)
                    .disabled(isLoading || !isFormValid) // ローディング中かフォームが無効なら押せない
                    
                }
                .padding(.top, 50)
            }
        }
        .onTapGesture {
            // 背景をタップしたらキーボードを閉じる
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }
        .onAppear {
            // 画面が表示されたときに、Googleアカウントの名前をdisplayNameに設定
            self.displayName = authViewModel.user?.displayName ?? ""
        }
    }
    
    // 年齢を検証する関数
    private func validateAge() {
        if let ageValue = Int(age) {
            if ageValue < 18 {
                ageValidationError = "18歳以下は利用できません"
            } else {
                ageValidationError = nil
            }
        } else if age.isEmpty {
            ageValidationError = nil // 空の場合はエラーなし
        } else {
            ageValidationError = "有効な数値を入力してください"
        }
    }
    
    // プロフィールを保存する関数
    private func saveProfile() {
        // 保存前にもう一度検証
        validateAge()
        guard isFormValid else { return }
        
        isLoading = true
        
        // --- ▼▼▼ 修正 ▼▼▼ ---
        // country引数をコメントアウトしました
        authViewModel.saveUserProfile(
            displayName: displayName,
            age: Int(age) ?? 0
            // country: country
        )
        // --- ▲▲▲ 修正 ▲▲▲ ---
    }
}

#Preview {
    CreateProfileView()
        .environmentObject(AuthViewModel())
}
