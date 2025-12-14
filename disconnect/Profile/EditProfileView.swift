import SwiftUI
import FirebaseFirestore

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var profileViewModel: ProfileViewModel
    
    // 編集用のState変数
    @State private var displayName: String = ""
    @State private var age: String = ""
    
    // --- ▼▼▼ コメントアウト（国関連） ▼▼▼ ---
    // @State private var country: String = "America"
    // --- ▲▲▲ コメントアウト（国関連） ▲▲▲ ---
    
    @State private var bio: String = ""
    @State private var ageValidationError: String? = nil
    @State private var showingSuccessAlert = false
    
    // --- ▼▼▼ コメントアウト（国関連） ▼▼▼ ---
    // private let countries = ["America", "England", "Japan"]
    // --- ▲▲▲ コメントアウト（国関連） ▲▲▲ ---
    
    private let bioMaxLength = 150
    
    // フォーム有効判定
    private var isFormValid: Bool {
        !displayName.isEmpty && !age.isEmpty && ageValidationError == nil
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                // --- 1. 背景デザイン ---
                LinearGradient(
                    gradient: Gradient(colors: [Color(hex: "0F2027"), Color(hex: "203A43"), Color(hex: "2C5364")]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .edgesIgnoringSafeArea(.all)
                
                ScrollView {
                    VStack(spacing: 30) {
                        
                        // --- 2. プロフィール画像エリア ---
                        VStack {
                            if let userProfile = profileViewModel.userProfile, !userProfile.icon_url.isEmpty {
                                AsyncImage(url: URL(string: userProfile.icon_url)) { image in
                                    image.resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 110, height: 110)
                                        .clipShape(Circle())
                                        .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 3))
                                        .shadow(color: .blue.opacity(0.5), radius: 15, x: 0, y: 5)
                                } placeholder: {
                                    ProgressView()
                                        .frame(width: 110, height: 110)
                                }
                            } else {
                                ZStack {
                                    Circle()
                                        .fill(LinearGradient(colors: [.gray.opacity(0.3), .gray.opacity(0.1)], startPoint: .top, endPoint: .bottom))
                                    Image(systemName: "person.fill")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 40)
                                        .foregroundColor(.white.opacity(0.5))
                                }
                                .frame(width: 110, height: 110)
                                .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 2))
                            }
                        }
                        .padding(.top, 20)
                        
                        // --- 3. 入力フォームエリア ---
                        VStack(spacing: 20) {
                            
                            // 名前入力
                            CustomTextField(
                                icon: "person.text.rectangle",
                                title: "名前",
                                placeholder: "表示名を入力",
                                text: $displayName
                            )
                            
                            // 年齢入力
                            VStack(alignment: .leading, spacing: 5) {
                                CustomTextField(
                                    icon: "calendar",
                                    title: "年齢",
                                    placeholder: "年齢を入力",
                                    text: $age,
                                    keyboardType: .numberPad
                                )
                                .onChange(of: age) {
                                    validateAge()
                                }
                                
                                if let error = ageValidationError {
                                    Text(error)
                                        .foregroundColor(.red)
                                        .font(.caption)
                                        .padding(.leading, 10)
                                }
                            }
                            
                            // --- ▼▼▼ コメントアウト（国関連UI） ▼▼▼ ---
                            // 国選択
                            /*
                            VStack(alignment: .leading, spacing: 8) {
                                Label("国", systemImage: "globe")
                                    .font(.caption)
                                    .foregroundColor(.white.opacity(0.8))
                                    .padding(.leading, 5)
                                
                                Menu {
                                    Picker("国を選択", selection: $country) {
                                        ForEach(countries, id: \.self) { countryName in
                                            Text(countryName).tag(countryName)
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Text(country.isEmpty ? "選択してください" : country)
                                            .foregroundColor(.white)
                                        Spacer()
                                        Image(systemName: "chevron.down")
                                            .foregroundColor(.white.opacity(0.7))
                                    }
                                    .padding()
                                    .background(.ultraThinMaterial)
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                    )
                                }
                            }
                            */
                            // --- ▲▲▲ コメントアウト（国関連UI） ▲▲▲ ---
                            
                            // Bio入力
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Label("自己紹介", systemImage: "text.quote")
                                        .font(.caption)
                                        .foregroundColor(.white.opacity(0.8))
                                    Spacer()
                                    Text("\(bio.count)/\(bioMaxLength)")
                                        .foregroundColor(bio.count > bioMaxLength ? .red : .gray)
                                        .font(.caption2)
                                }
                                .padding(.leading, 5)
                                
                                TextEditor(text: $bio)
                                    .frame(height: 100)
                                    .padding(8)
                                    .scrollContentBackground(.hidden)
                                    .background(.ultraThinMaterial)
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                    )
                                    .onChange(of: bio) {
                                        if bio.count > bioMaxLength {
                                            bio = String(bio.prefix(bioMaxLength))
                                        }
                                    }
                            }
                        }
                        .padding(.horizontal)
                        
                        // エラーメッセージ
                        if let errorMessage = profileViewModel.errorMessage {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                                .padding(.horizontal)
                        }
                        
                        // --- 4. 保存ボタン ---
                        Button(action: saveProfile) {
                            HStack {
                                if profileViewModel.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text("保存する")
                                        .font(.headline)
                                        .bold()
                                    Image(systemName: "checkmark.circle.fill")
                                }
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(
                                LinearGradient(
                                    colors: isFormValid ? [Color.blue, Color.purple] : [Color.gray, Color.gray.opacity(0.5)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(30)
                            .shadow(color: isFormValid ? Color.blue.opacity(0.4) : Color.clear, radius: 10, x: 0, y: 5)
                        }
                        // 名前か年齢が未入力、またはエラーがある場合は押せないようにする
                        .disabled(profileViewModel.isLoading || !isFormValid)
                        .padding(.horizontal)
                        .padding(.bottom, 30)
                        .opacity(isFormValid ? 1.0 : 0.7)
                    }
                }
            }
            .dismissKeyboardOnTap()
            
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") {
                        dismiss()
                    }
                    .foregroundColor(.white)
                }
                ToolbarItem(placement: .principal) {
                    Text("プロフィール編集")
                        .font(.headline)
                        .foregroundColor(.white)
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
        }
        .onAppear {
            if let userProfile = profileViewModel.userProfile {
                displayName = userProfile.display_name
                age = userProfile.age != nil ? "\(userProfile.age!)" : ""
                
                // --- ▼▼▼ コメントアウト（国データの読み込み） ▼▼▼ ---
                /*
                if let savedCountry = userProfile.country, !savedCountry.isEmpty {
                    country = savedCountry
                }
                */
                // --- ▲▲▲ コメントアウト（国データの読み込み） ▲▲▲ ---
                
                bio = userProfile.bio ?? ""
                // デバッグログ: データ読み込み確認
                print("DEBUG: Profile loaded onAppear. Name: \(displayName), Age: \(age)")
            } else {
                print("DEBUG: userProfile is nil onAppear.")
            }
        }
        .onChange(of: profileViewModel.successMessage) {
            if profileViewModel.successMessage != nil {
                showingSuccessAlert = true
                print("DEBUG: Success message received. Showing alert.")
            }
        }
        .alert("完了", isPresented: $showingSuccessAlert) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text(profileViewModel.successMessage ?? "プロフィールを更新しました")
        }
    }
    
    private func validateAge() {
        if let ageValue = Int(age) {
            if ageValue < 18 {
                ageValidationError = "18歳以下は利用できません"
            } else if ageValue > 120 {
                ageValidationError = "有効な年齢を入力してください"
            } else {
                ageValidationError = nil
            }
        } else if age.isEmpty {
            ageValidationError = nil
        } else {
            ageValidationError = "有効な数値を入力してください"
        }
    }
    
    private func saveProfile() {
        print("DEBUG: Save button pressed.")
        validateAge()
        
        // 通常はButtonのdisabledで弾かれるが、万が一のためにガード
        guard isFormValid else {
            print("DEBUG: ❌ Validation failed inside saveProfile.")
            print("DEBUG: - displayName isEmpty: \(displayName.isEmpty)")
            print("DEBUG: - age isEmpty: \(age.isEmpty)")
            print("DEBUG: - ageValidationError: \(ageValidationError ?? "nil")")
            return
        }
        
        print("DEBUG: ✅ Form is valid. Triggering update...")
        
        let ageInt = Int(age)
        profileViewModel.updateUserProfile(
            displayName: displayName,
            age: ageInt,
            // --- ▼▼▼ コメントアウト（国データの保存） ▼▼▼ ---
            // country: country.isEmpty ? nil : country,
            // --- ▲▲▲ コメントアウト（国データの保存） ▲▲▲ ---
            bio: bio.isEmpty ? nil : bio
        )
    }
}

// --- デザイン用ヘルパーコンポーネント ---

struct CustomTextField: View {
    let icon: String
    let title: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundColor(.white.opacity(0.8))
                .padding(.leading, 5)
            
            HStack {
                TextField(placeholder, text: $text)
                    .keyboardType(keyboardType)
                    .foregroundColor(.white)
                    .accentColor(.cyan)
            }
            .padding()
            .background(.ultraThinMaterial)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

// --- Preview ---
#Preview {
    EditProfileView(profileViewModel: {
        let viewModel = ProfileViewModel()
        viewModel.userProfile = UserProfile(
            id: "test",
            display_name: "Taro Yamada",
            created_at: Timestamp(),
            email: "test@test.com",
            icon_url: "",
            age: 25,
            startTime: nil,
            lastUpdated: nil,
            TuneTime: nil,
            last_tunetime: "1120",
            longest: nil,
            sum_all: nil,
            sum_week: nil,
            fcmToken: nil,
            friends: nil,
            bio: "SwiftUIを勉強中です。"
        )
        return viewModel
    }())
}
