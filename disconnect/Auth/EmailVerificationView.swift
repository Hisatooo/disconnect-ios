import SwiftUI

struct EmailVerificationView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    
    // UI更新用のローディング状態
    @State private var isChecking = false
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 30) {
                Spacer()
                
                Image(systemName: "envelope.badge.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                Text("メールアドレスの確認")
                    .font(.largeTitle).bold()
                    .foregroundColor(.white)
                
                Text("以下のメールアドレスに確認メールを送信しました。\n\nメール内のリンクをタップしてから、\n下の「確認完了」ボタンを押してください。")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.gray)
                    .padding(.horizontal)
                
                Text(authViewModel.user?.email ?? "")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding(.bottom, 20)
                
                // --- 確認完了ボタン ---
                Button(action: {
                    isChecking = true
                    authViewModel.checkEmailVerification()
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                        isChecking = false
                    }
                }) {
                    if isChecking {
                        ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("確認完了しました")
                            .bold()
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }
                }
                .padding(.horizontal, 40)
                .disabled(isChecking)
                
                // --- 再送信ボタン ---
                Button(action: {
                    authViewModel.sendVerificationEmail()
                }) {
                    Text("確認メールが届かない場合は再送信")
                        .font(.footnote)
                        .foregroundColor(.blue)
                        .underline()
                }
                .padding(.top, 10)
                
                // エラーメッセージ表示
                if let errorMessage = authViewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                        .padding(.top, 10)
                }
                
                Spacer()
                
                // --- やり直し用 ---
                Button(action: {
                    authViewModel.signOut()
                }) {
                    HStack {
                        Image(systemName: "arrow.left.circle")
                        Text("ログイン画面に戻る")
                    }
                    .foregroundColor(.red)
                }
                .padding(.bottom, 40)
            }
        }
    }
}
