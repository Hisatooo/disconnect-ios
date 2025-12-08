import SwiftUI

// 遷移先の種類を定義
enum AppDestination: Hashable {
    case chat(chatId: String)       // チャット画面 (ID付き)
    case profile(userId: String)    // プロフィール画面 (ID付き)
    case notificationList           // 通知一覧
    // 必要に応じて追加
}

class NavigationManager: ObservableObject {
    static let shared = NavigationManager()
    
    // ナビゲーションパス（画面遷移の履歴）
    @Published var path = NavigationPath()
    
    // 特定の画面へ遷移するメソッド
    func navigate(to destination: AppDestination) {
        // メインスレッドで実行保証
        DispatchQueue.main.async {
            // 必要ならパスをリセットしてトップに戻してから遷移するなどの処理もここで可能
            // self.path = NavigationPath() 
            
            self.path.append(destination)
        }
    }
    
    // 全て戻る
    func popToRoot() {
        DispatchQueue.main.async {
            self.path = NavigationPath()
        }
    }
}
