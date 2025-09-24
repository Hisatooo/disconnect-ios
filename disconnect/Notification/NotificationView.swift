import SwiftUI

// ViewModelはプレースホルダーとしてView内に定義
class NotificationViewModel: ObservableObject {
    @Published var notifications: [NotificationItem] = DummyData.notifications
}

struct NotificationView: View {
    @StateObject private var viewModel = NotificationViewModel()
    
    var body: some View {
        ZStack {
            // 背景色を指定
            Color.appBackground.ignoresSafeArea()
            
            // 通知がない場合の表示
            if viewModel.notifications.isEmpty {
                Text("通知はまだありません")
                    .foregroundColor(.gray)
            } else {
                List {
                    ForEach(viewModel.notifications) { notification in
                        // 通知の種類に応じて表示するViewを切り替える
                        notificationRow(for: notification)
                            .listRowInsets(EdgeInsets()) // セルの余白をなくす
                            .listRowSeparator(.hidden) // 区切り線を非表示
                            .listRowBackground(Color.appBackground) // セルの背景色
                    }
                }
                .listStyle(.plain) // Listのスタイル
            }
        }
        .navigationTitle("通知")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    /// 通知の種類に応じて適切なUI雛形を返すヘルパーメソッド
    @ViewBuilder
    private func notificationRow(for item: NotificationItem) -> some View {
        VStack(spacing: 0) {
            switch item.type {
            case .message(let user, let message):
                MessageNotificationRow(user: user, message: message)
                
            case .follow(let user, let isFollowed):
                FollowNotificationRow(user: user, isFollowed: isFollowed)
                
            case .system(let title, let message):
                SystemNotificationRow(title: title, message: message)
                
            case .like(let user, let postPreview):
                LikeNotificationRow(user: user, postPreview: postPreview)
                
            case .comment(let user, let comment):
                CommentNotificationRow(user: user, comment: comment)
            }
            Divider().background(Color.gray.opacity(0.5))
        }
    }
}

// MARK: - Preview
struct NotificationView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            NotificationView()
        }
        .preferredColorScheme(.dark)
    }
}
