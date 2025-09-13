import SwiftUI
import GoogleSignInSwift // Googleの公式UIボタンを使うためにインポート

struct LoginView: View {
    // 親View(ContentView)から渡されたAuthViewModelを受け取る
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        ZStack {
            // 背景を黒に設定
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 20) {
                Spacer()
                
                // アプリアイコンやロゴなどをここに配置できます
                Image(systemName: "tuningfork")
                    .font(.system(size: 80))
                    .foregroundColor(.white)
                
                Text("TuneOutへようこそ")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.top, 20)
                
                Text("Googleアカウントでサインインして\n始めましょう")
                    .font(.headline)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.bottom, 40)
                
                // --- Googleサインインボタン ---
                // GoogleSignInSwiftライブラリが提供する公式UI
                GoogleSignInButton(viewModel: GoogleSignInButtonViewModel(scheme: .dark, style: .wide, state: .normal)) {
                    // ボタンがタップされたらViewModelのログイン処理を呼び出す
                    authViewModel.signInWithGoogle()
                }
                .padding(.horizontal, 40)
                
                Spacer()
            }
        }
    }
}

#Preview {
    LoginView()
        // プレビューでもViewModelが使えるように、仮のインスタンスを渡す
        .environmentObject(AuthViewModel())
}

