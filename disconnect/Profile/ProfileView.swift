import SwiftUI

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
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 25) {
                        
                        // --- 2. ヘッダーエリア（アイコン・名前・UserID・編集） ---
                        HeaderSection(userProfile: userProfile) {
                            showingEditProfile = true
                        }
                        
                        // --- 3. Bio（自己紹介）カード ---
                        if let bio = userProfile.bio, !bio.isEmpty {
                            BioCard(bio: bio)
                        }
                        
                        // --- 4. 詳細情報グリッド (年齢・国など) ---
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 15) {
                            // 【修正】アイコンを砂時計に変更
                            InfoCard(icon: "hourglass", title: "Age", value: userProfile.age != nil ? "\(userProfile.age!)" : "-")
                            InfoCard(icon: "globe.asia.australia.fill", title: "Country", value: userProfile.country ?? "-")
                        }
                        .padding(.horizontal)
                        
                        // --- 5. サインアウトボタン ---
                        Button(action: {
                            authViewModel.signOut()
                        }) {
                            HStack {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                Text("サインアウト")
                            }
                            .fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red.opacity(0.8))
                            .cornerRadius(15)
                            .shadow(radius: 5)
                        }
                        .padding(.horizontal)
                        .padding(.top, 20)
                        
                        // 【修正】タブバー被り防止のための余白
                        Color.clear.frame(height: 100)
                    }
                    .padding(.top, 20)
                }
                .refreshable {
                    profileViewModel.fetchUserProfile()
                }
                
            } else {
                // ロード中
                VStack {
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
        .onAppear {
            profileViewModel.fetchUserProfile()
        }
        .sheet(isPresented: $showingEditProfile) {
            EditProfileView(profileViewModel: profileViewModel)
        }
    }
}

// MARK: - サブコンポーネント

// 1. ヘッダーセクション
struct HeaderSection: View {
    let userProfile: UserProfile
    var onEditTap: () -> Void
    
    var body: some View {
        VStack(spacing: 15) {
            // アイコン画像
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
            
            // 名前とユーザーID
            VStack(spacing: 5) {
                Text(userProfile.display_name)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.3), radius: 2, x: 0, y: 2)
                
                // 【修正】UserIDをここに移動 (Emailは削除済)
                // コピーしやすいように長押し等の配慮も可能ですが、まずはシンプルに表示
                Text("ID: \(userProfile.id ?? "Unknown")")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.black.opacity(0.2))
                    .cornerRadius(8)
                    .onTapGesture {
                        // タップでコピーする機能をつける場合
                        if let id = userProfile.id {
                            UIPasteboard.general.string = id
                        }
                    }
            }
        }
    }
}

// 2. Bio（自己紹介）カード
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
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .padding(.horizontal)
    }
}

// 3. 情報カード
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
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.black.opacity(0.2))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}

#Preview {

    ProfileView()

        .environmentObject(AuthViewModel())

}
