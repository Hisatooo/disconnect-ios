import SwiftUI
import FirebaseFirestore

struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var profileViewModel = ProfileViewModel()
    
    // 編集画面の表示フラグ
    @State private var showingEditProfile = false
    
    var body: some View {
        ZStack {
            // --- 1. 背景 ---
            LinearGradient(
                gradient: Gradient(colors: [Color(hex: "0F2027"), Color(hex: "203A43"), Color(hex: "2C5364")]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)
            
            if let userProfile = profileViewModel.userProfile {
                // --- 正常にデータが取得できた場合 ---
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 25) {
                        
                        // ヘッダーエリア (IDコピー機能付き)
                        HeaderSection(userProfile: userProfile) {
                            showingEditProfile = true
                        }
                        
                        // Bioカード
                        if let bio = userProfile.bio, !bio.isEmpty {
                            BioCard(bio: bio)
                        }
                        
                        // 詳細情報グリッド
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                            // Age
                            InfoCard(icon: "hourglass", title: "Age", value: userProfile.age != nil ? "\(userProfile.age!)" : "-")
                            
                            // Last Session
                            if let lastTune = userProfile.TuneTime {
                                InfoCard(
                                    icon: "clock.arrow.circlepath",
                                    title: "Last Session",
                                    value: formatDate(lastTune)
                                )
                            }
                            
                            // Best Record
                            if let longest = userProfile.longest {
                                InfoCard(
                                    icon: "trophy.fill",
                                    title: "Best Record",
                                    value: formatMinutesToDuration(Int(longest))
                                )
                            }
                            
                            // Total Focus
                            if let sumAll = userProfile.sum_all {
                                InfoCard(
                                    icon: "chart.bar.fill",
                                    title: "Total Focus",
                                    value: formatMinutesToDuration(Int(sumAll))
                                )
                            }
                            
                            // Last Updated
                            if let lastUpdated = userProfile.lastUpdated {
                                InfoCard(
                                    icon: "arrow.triangle.2.circlepath",
                                    title: "Updated",
                                    value: formatDate(lastUpdated)
                                )
                            }
                        }
                        .padding(.horizontal)
                        
                        // --- サインアウトボタン (透明感のあるデザインに変更) ---
                        Button(action: {
                            Task {
                                await profileViewModel.deleteFCMToken()
                                authViewModel.signOut()
                            }
                        }) {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("サインアウト")
                            }
                            .fontWeight(.semibold)
                            .foregroundColor(.white.opacity(0.9))
                            .frame(maxWidth: .infinity)
                            .padding()
                            // ▼▼▼ 修正: すりガラス効果 + 薄い赤色 ▼▼▼
                            .background(.ultraThinMaterial) // 背景をぼかす
                            .background(Color.red.opacity(0.7)) // 色味を足す
                            .cornerRadius(20)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(Color.white.opacity(0.2), lineWidth: 1) // 枠線
                            )
                            .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 5)
                        }
                        .padding(.horizontal)
                        .padding(.top, 20)
                        
                        // タブバー被り防止のための余白
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 20)
                }
                .refreshable {
                    profileViewModel.fetchUserProfile()
                }
                
            } else {
                // --- データ未取得 (ロード中 または エラー) ---
                VStack(spacing: 20) {
                    if profileViewModel.errorMessage != nil {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.yellow)
                        
                        Text("読み込みに失敗しました")
                            .font(.headline)
                            .foregroundColor(.white)
                        
                        Button(action: {
                            profileViewModel.fetchUserProfile()
                        }) {
                            Text("再読み込み")
                                .fontWeight(.bold)
                                .padding()
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    } else {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(1.5)
                        Text("Loading Profile...")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.7))
                            .padding(.top, 10)
                    }
                }
            }
        }
        .onAppear {
            profileViewModel.fetchUserProfile()
        }
        .alert("エラー", isPresented: $profileViewModel.showErrorAlert) {
            Button("OK") { }
        } message: {
            Text(profileViewModel.errorMessage ?? "不明なエラーが発生しました")
        }
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView(profileViewModel: profileViewModel)
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatMinutesToDuration(_ minutes: Int) -> String {
        let h = minutes / 60
        let m = minutes % 60
        if h > 0 {
            return "\(h)h \(m)m"
        } else {
            return "\(m)m"
        }
    }
    
    private func formatDate(_ timestamp: Timestamp) -> String {
        let date = timestamp.dateValue()
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "ja_JP")
        return formatter.string(from: date)
    }
}

// MARK: - Subcomponents

struct HeaderSection: View {
    let userProfile: UserProfile
    var onEditTap: () -> Void
    
    // コピー状態管理用
    @State private var isCopied = false
    
    var body: some View {
        VStack(spacing: 15) {
            // アイコン
            ZStack(alignment: .bottomTrailing) {
                AsyncImage(url: URL(string: userProfile.icon_url)) { image in
                    image.resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 130, height: 130)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(Color.white, lineWidth: 4))
                        .shadow(color: .cyan.opacity(0.6), radius: 20, x: 0, y: 10)
                } placeholder: {
                    ZStack {
                        Circle().fill(Color.gray.opacity(0.3))
                        ProgressView()
                    }
                    .frame(width: 130, height: 130)
                }
                
                // 編集ボタン
                Button(action: onEditTap) {
                    Image(systemName: "pencil")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(10)
                        .background(Circle().fill(Color.blue))
                        .shadow(radius: 5)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                }
                .offset(x: 5, y: 5)
            }
            
            // 名前とID
            VStack(spacing: 8) {
                Text(userProfile.display_name)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 2)
                
                // ▼▼▼ 修正: IDコピー機能の改善 ▼▼▼
                Button(action: {
                    if let id = userProfile.id {
                        // クリップボードにコピー
                        UIPasteboard.general.string = id
                        // 触覚フィードバック
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        // アニメーション
                        withAnimation { isCopied = true }
                        // 2秒後に戻す
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            withAnimation { isCopied = false }
                        }
                    }
                }) {
                    HStack(spacing: 6) {
                        if isCopied {
                            Image(systemName: "checkmark")
                                .font(.caption)
                                .foregroundColor(.green)
                            Text("コピーしました")
                                .font(.caption)
                                .foregroundColor(.green)
                        } else {
                            Text("ID: \(userProfile.id ?? "Unknown")")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                            
                            Image(systemName: "square.on.square") // コピーアイコン
                                .font(.caption2)
                                .foregroundColor(.white.opacity(0.5))
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isCopied ? Color.green.opacity(0.5) : Color.white.opacity(0.2), lineWidth: 1)
                    )
                }
                .disabled(isCopied) // コピー直後は連打防止
                // ▲▲▲▲▲▲
            }
        }
    }
}

struct BioCard: View {
    let bio: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "quote.opening")
                    .foregroundColor(.white.opacity(0.5))
                Text("About Me")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white.opacity(0.7))
                Spacer()
            }
            Text(bio)
                .font(.body)
                .foregroundColor(.white)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .background(.ultraThinMaterial)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1), lineWidth: 1))
        .padding(.horizontal)
    }
}

struct InfoCard: View {
    let icon: String
    let title: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.cyan)
                Text(title)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
            }
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.black.opacity(0.2))
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1), lineWidth: 1))
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthViewModel())
}
