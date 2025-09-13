import SwiftUI

struct IsLoginView: View {
    // AuthViewModelのインスタンスを生成し、アプリのライフサイクル boyunca 保持
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some View {
        // viewModelのuserプロパティがnilかどうかで表示を切り替える
        if authViewModel.user != nil {
            // ログインしている場合：タブバーのあるメイン画面を表示
            // .environmentObjectを使って、下の階層のViewでもauthViewModelを使えるようにする
            ContentView()
                .environmentObject(authViewModel)
        } else {
            // ログインしていない場合：LoginViewを表示
            LoginView()
                .environmentObject(authViewModel)
        }
    }
}

#Preview {
    ContentView()
}
