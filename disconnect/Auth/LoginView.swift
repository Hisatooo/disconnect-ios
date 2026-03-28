import SwiftUI
import GoogleSignInSwift
import AuthenticationServices

struct LoginView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.colorScheme) var colorScheme
    
    // メールログイン用のState変数
    @State private var email = ""
    @State private var password = ""
    @State private var isSignUpMode = false // ログインモード(false)か新規登録モード(true)か
    
    var body: some View {
        ZStack {
            // 背景色 (ZStackの一番奥)
            Color.black.edgesIgnoringSafeArea(.all)
            
            // コンテンツ
            ScrollView {
                VStack(spacing: 20) {
                    Spacer(minLength: 50)
                    
                    // --- ロゴとタイトル ---
                    Image(systemName: "tuningfork")
                        .font(.system(size: 80))
                        .foregroundColor(.white)
                    
                    Text(isSignUpMode ? "アカウント作成" : "(DIS)CONNECTへようこそ")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.top, 10)
                    
                    // --- メール・パスワード入力フォーム ---
                    VStack(spacing: 15) {
                        TextField("メールアドレス", text: $email)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(10)
                            .foregroundColor(.white)
                            .colorScheme(.dark)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                            )
                        
                        SecureField("パスワード", text: $password)
                            .padding()
                            .background(Color.gray.opacity(0.2))
                            .cornerRadius(10)
                            .foregroundColor(.white)
                            .colorScheme(.dark)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                            )
                        
                        // 実行ボタン（ログイン or 新規登録）
                        Button(action: {
                            if isSignUpMode {
                                authViewModel.signUpWithEmail(email: email, password: password)
                            } else {
                                authViewModel.signInWithEmail(email: email, password: password)
                            }
                        }) {
                            Text(isSignUpMode ? "新規登録" : "ログイン")
                                .bold()
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue) // アクセントカラー
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 20)
                    
                    // エラーメッセージ表示
                    if let errorMessage = authViewModel.errorMessage {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    
                    // --- モード切り替えボタン ---
                    Button(action: {
                        withAnimation {
                            isSignUpMode.toggle()
                            authViewModel.errorMessage = nil // 切り替え時にエラーを消す
                        }
                    }) {
                        Text(isSignUpMode ? "すでにアカウントをお持ちの方はこちら" : "アカウントをお持ちでない方はこちら")
                            .font(.footnote)
                            .foregroundColor(.gray)
                            .underline()
                    }
                    .padding(.bottom, 10)
                    
                    // --- 区切り線 ---
                    HStack {
                        Rectangle().frame(height: 1).foregroundColor(.gray)
                        Text("または").font(.caption).foregroundColor(.gray)
                        Rectangle().frame(height: 1).foregroundColor(.gray)
                    }
                    .padding(.horizontal, 40)
                    .padding(.vertical, 10)
                    
                    // --- ソーシャルログインボタン ---
                    VStack(spacing: 15) {
                        // Apple Sign In
                        SignInWithAppleButton(
                            .signIn,
                            onRequest: { request in
                                print("🍎 Appleボタン押下: リクエスト作成")
                                authViewModel.handleSignInWithAppleRequest(request)
                            },
                            onCompletion: { result in
                                print("🍎 Appleボタン完了: \(result)")
                                authViewModel.handleSignInWithAppleCompletion(result)
                            }
                        )
                        .signInWithAppleButtonStyle(.white)
                        .frame(height: 50)
                        
                        // Google Sign In
                        GoogleSignInButton(
                            viewModel: GoogleSignInButtonViewModel(
                                scheme: .dark,
                                style: .wide,
                                state: .normal
                            )
                        ) {
                            authViewModel.signInWithGoogle()
                        }
                        .frame(height: 50)
                    }
                    .padding(.horizontal, 40)
                    
                    Spacer(minLength: 50)
                }
                .frame(maxWidth: .infinity) // コンテンツを横幅いっぱいに広げる
                
                // 【重要】ボタン以外の背景部分をタップしたときだけキーボードを閉じる
                // これにより、Appleログインボタンなどのタップ操作を阻害しません
                .background(
                    Color.black.opacity(0.001) // ほぼ透明なビューを配置してタップを検知
                        .onTapGesture {
                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                        }
                )
            }
            // 【重要】スクロール操作で即座にキーボードを閉じる
            .scrollDismissesKeyboard(.immediately)
        }
    }
}

#Preview {
    LoginView()
        .environmentObject(AuthViewModel())
}
