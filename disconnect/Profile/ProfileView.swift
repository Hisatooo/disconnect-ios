//
//  ProfileView.swift
//  disconnect
//
//  Created by 牛嶋　叶志朗 on 2025/09/08.
//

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
                            AsyncImage(url: URL(string: userProfile.icon_url)) { image in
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
                            Text(userProfile.display_name)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                            
                            // メールアドレス
                            Text(userProfile.email)
                                .font(.headline)
                                .foregroundColor(.gray)
                            
                            // --- 詳細情報 ---
                            VStack(alignment: .leading, spacing: 15) {
                                ProfileDetailRow(icon: "person.fill", label: "年齢", value: "\(userProfile.age)")
                                ProfileDetailRow(icon: "globe.asia.australia.fill", label: "国", value: userProfile.country)
                            }
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(15)
                            .padding(.horizontal)
                            
                            // --- ▼▼▼ ここからが修正箇所 ▼▼▼ ---
                            
                            // --- ログアウトボタンをScrollViewの中に移動 ---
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
                            .padding(.top, 30) // 上の要素との間隔を調整
                            
                            // --- ▲▲▲ ここまでが修正箇所 ▲▲▲ ---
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

