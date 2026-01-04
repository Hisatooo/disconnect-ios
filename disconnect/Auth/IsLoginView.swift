
import SwiftUI

struct IsLoginView: View {
    @StateObject private var authViewModel = AuthViewModel()

    var body: some View {
        Group {
            if let user = authViewModel.user {

                // 1) メール未確認
                if user.isEmailVerified == false {
                    EmailVerificationView()
                        .environmentObject(authViewModel)

                } else {
                    // 2) メール確認済み → プロフィール有無で分岐
                    if authViewModel.userProfileExists == false {
                        CreateProfileView()
                            .environmentObject(authViewModel)
                    } else if authViewModel.userProfileExists == true {
                        ContentView()
                            .environmentObject(authViewModel)
                    } else {
                        // userProfileExists がまだ判定中（nil）
                        ProgressView()
                            .tint(.white)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.black.ignoresSafeArea())
                    }
                }

            } else {
                LoginView()
                    .environmentObject(authViewModel)
            }
        }
    }
}
