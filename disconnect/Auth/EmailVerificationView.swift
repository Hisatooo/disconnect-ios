import SwiftUI

struct EmailVerificationView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        ZStack {
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 30) {
                Image(systemName: "envelope.circle.fill")
                    .font(.system(size: 100))
                    .foregroundColor(.blue)
                
                Text("メールアドレスの確認")
                    .font(.largeTitle).bold()
                    .foregroundColor(.white)
                
                Text("\(authViewModel.user?.email ?? "") 宛に確認メールを送信しました。\nメール内のリンクをタップしてから、下のボタンを押してください。")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.gray)
                    .padding(.horizontal)
                
                // 確認完了ボタン
                Button(action: {
                    authViewModel.checkEmailVerification()
                }) {
                    Text("確認完了しました")
                        .bold()
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }
                .padding(.horizontal)
                
                // メール再送信ボタン
                Button("確認メールを再送信") {
                    authViewModel.sendVerificationEmail()
                }
                .foregroundColor(.blue)
                .font(.footnote)
                
                Spacer().frame(height: 20)
                
                // 間違ったメアドで登録した場合のログアウト用
                Button("ログアウト / 別のアカウントで登録") {
                    authViewModel.signOut()
                }
                .foregroundColor(.red)
                .font(.footnote)
            }
            .padding()
        }
    }
}