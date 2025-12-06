import SwiftUI
import UserNotifications // ★追加: バッジ操作のために必要

struct NotificationView: View {
    // 外部ファイル(NotificationViewModel.swift)にある本物のViewModelを使用
    @StateObject private var viewModel = NotificationViewModel()
    
    var body: some View {
        ZStack {
            // 背景色を指定
            Color.black.ignoresSafeArea()
            
            // 通知がない場合の表示
            if viewModel.notifications.isEmpty {
                VStack {
                    Image(systemName: "bell.slash")
                        .font(.largeTitle)
                        .padding(.bottom, 10)
                    Text("通知はまだありません")
                }
                .foregroundColor(.gray)
            } else {
                List {
                    ForEach(viewModel.notifications) { notification in
                        // 通知の種類に応じて表示するViewを切り替える
                        notificationRow(for: notification)
                            .listRowInsets(EdgeInsets()) // セルの余白をなくす
                            .listRowSeparator(.hidden) // 区切り線を非表示
                            .listRowBackground(Color.clear) // セルの背景色
                    }
                    // スワイプ削除機能
                    .onDelete(perform: viewModel.deleteNotification)
                }
                .listStyle(.plain) // Listのスタイル
            }
        }
        .navigationTitle("通知")
        .navigationBarTitleDisplayMode(.inline)
        // ★★★ 追加: この画面が開かれたらバッジを消す処理 ★★★
        .onAppear {
            resetBadgeCount()
        }
    }
    
    // バッジを0にする関数
    private func resetBadgeCount() {
        // iOS 16以降のモダンな書き方
        UNUserNotificationCenter.current().setBadgeCount(0) { error in
            if let error = error {
                print("バッジのリセットに失敗しました: \(error.localizedDescription)")
            } else {
                print("バッジをクリアしました")
            }
        }
    }
    
    /// 通知の種類に応じて適切なUI雛形を返すヘルパーメソッド
    @ViewBuilder
    private func notificationRow(for item: NotificationItem) -> some View {
        VStack(spacing: 0) {
            switch item.type {
            case .message(let user, let message):
                HStack {
                    userIconView(url: user.icon_url)
                    VStack(alignment: .leading) {
                        Text(user.display_name).bold().foregroundColor(.white)
                        Text(message).font(.subheadline).foregroundColor(.gray).lineLimit(2)
                    }
                    Spacer()
                }
                .padding()
                
            case .friendRequest(let user):
                HStack {
                    userIconView(url: user.icon_url)
                    VStack(alignment: .leading) {
                        Text(user.display_name).bold().foregroundColor(.white)
                        Text("フレンド申請が届いています").font(.caption).foregroundColor(.gray)
                    }
                    Spacer()
                    Image(systemName: "person.badge.plus.fill")
                        .foregroundColor(.blue)
                }
                .padding()
                
            case .system(let title, let message):
                HStack {
                    Image(systemName: "exclamationmark.bubble.fill")
                        .resizable()
                        .frame(width: 40, height: 40)
                        .foregroundColor(.yellow)
                        .padding(5)
                        .background(Color.gray.opacity(0.3))
                        .clipShape(Circle())
                    
                    VStack(alignment: .leading) {
                        Text(title).bold().foregroundColor(.white)
                        Text(message).font(.caption).foregroundColor(.gray)
                    }
                    Spacer()
                }
                .padding()
                
            case .like(let user, let postTitle):
                HStack {
                    userIconView(url: user.icon_url)
                    VStack(alignment: .leading) {
                        Text(user.display_name).bold().foregroundColor(.white)
                        Text("「\(postTitle)」にいいねしました").font(.caption).foregroundColor(.gray)
                    }
                    Spacer()
                    Image(systemName: "heart.fill")
                        .foregroundColor(.pink)
                }
                .padding()
                
            case .reply(let user, let comment):
                HStack {
                    userIconView(url: user.icon_url)
                    VStack(alignment: .leading) {
                        Text(user.display_name).bold().foregroundColor(.white)
                        Text("返信: \(comment)").font(.subheadline).foregroundColor(.gray)
                    }
                    Spacer()
                    Image(systemName: "bubble.left.fill")
                        .foregroundColor(.green)
                }
                .padding()
                
            case .unknown:
                EmptyView()
            }
            
            Divider().background(Color.gray.opacity(0.5))
        }
    }
    
    private func userIconView(url: String) -> some View {
        AsyncImage(url: URL(string: url)) { image in
            image.resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            Color.gray
        }
        .frame(width: 45, height: 45)
        .clipShape(Circle())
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
