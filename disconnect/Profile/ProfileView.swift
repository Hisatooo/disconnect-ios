// ファイル名: ProfileView.swift

import SwiftUI

struct ProfileView: View {
    // ログイン状態を管理するViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    // プロフィールデータを管理するViewModel
    @StateObject private var profileViewModel = ProfileViewModel()
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack {
                if let userProfile = profileViewModel.userProfile {
                    // --- プロフィール情報表示 ---
                    ScrollView {
                        VStack(spacing: 20) {
                            // アイコン画像
                            // ▼▼▼ 修正箇所 ▼▼▼
                            AsyncImage(url: URL(string: userProfile.icon_url)) { image in
                            // ▲▲▲ 修正箇所 ▲▲▲
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.white, lineWidth: 4))
                                    .shadow(radius: 10)
                            } placeholder: {
                                ProgressView()
                                    .frame(width: 120, height: 120)
                            }
                            .padding(.top, 40)
                            
                            // 表示名
                            // ▼▼▼ 修正箇所 ▼▼▼
                            Text(userProfile.display_name)
                            // ▲▲▲ 修正箇所 ▲▲▲
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                            
                            // メールアドレス (emailは元々camelCaseだったので修正不要)
                            Text(userProfile.email)
                                .font(.headline)
                                .foregroundColor(.gray)
                            
                            // --- 詳細情報 ---
                            VStack(alignment: .leading, spacing: 15) {
                                // ▼▼▼ 修正箇所 (ageとcountryもオプショナル型にしたため安全に表示) ▼▼▼
                                ProfileDetailRow(icon: "person.fill", label: "年齢", value: "\(userProfile.age ?? 0)")
                                ProfileDetailRow(icon: "globe.asia.australia.fill", label: "国", value: userProfile.country ?? "未設定")
                                // ▲▲▲ 修正箇所 ▲▲▲
                            }
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(15)
                            .padding(.horizontal)
                            
                            // --- ログアウトボタン ---
                            Button(action: {
                                authViewModel.signOut()
                            }) {
                                Text("サインアウト")
                                    .bold()
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(Color.red)
                                    .cornerRadius(10)
                            }
                            .padding(.horizontal)
                            .padding(.top, 30)
                        }
                    }
                    
                } else {
                    // データ取得中のローディング表示
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                }
            }
        }
        .onAppear {
            // 画面が表示されたときにプロフィール情報を取得
            profileViewModel.fetchUserProfile()
        }
    }
}

// プロフィールの詳細情報を表示するためのヘルパーView
struct ProfileDetailRow: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.white)
            Text(label)
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .foregroundColor(.white)
                .fontWeight(.semibold)
        }
    }
}

#Preview {
    ProfileView()
        .environmentObject(AuthViewModel())
}
