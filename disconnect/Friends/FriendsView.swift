import SwiftUI

// MARK: - FriendsView
/// フレンドのオンライン状況などを表示するメインのView
struct FriendsView: View {
    // FriendsViewModelのインスタンスを生成し、Viewのライフサイクルと連動させます
    @StateObject private var viewModel = FriendsViewModel()
    
    var body: some View {
        NavigationStack {
            // ZStackを使って、背景色とコンテンツを重ねます
            ZStack {
                // アプリ共通の背景色を設定し、画面全体に広げます
                // ※別途 Assets.xcassets で "appBackground" という名前のColor Set定義が必要です
                Color("appBackground").ignoresSafeArea()
            
                // ScrollViewを追加し、コンテンツが画面に収まらない場合にスクロールできるようにします
                ScrollView {
                    // LazyVStackは、画面に表示される要素だけを生成するため、パフォーマンスが良いです
                    LazyVStack(alignment: .leading, spacing: 20) {
                        
                        // --- アクティブなフレンドのセクション ---
                        if !viewModel.activeUsers.isEmpty {
                            Section(header: Text("Active Friends").font(.headline).foregroundColor(.gray).padding(.horizontal)) {
                                ForEach(viewModel.activeUsers) { user in
                                    UserRowView(user: user)
                                }
                            }
                        }
                        
                        // --- オフラインのフレンドのセクション ---
                        if !viewModel.inactiveUsers.isEmpty {
                            Section(header: Text("Offline Friends").font(.headline).foregroundColor(.gray).padding(.horizontal)) {
                                ForEach(viewModel.inactiveUsers) { user in
                                    UserRowView(user: user)
                                }
                            }
                        }
                    }
                    .padding(.vertical)
                }
                // --- 画面を下に引っ張って更新する機能 ---
                .refreshable {
                    // viewModelのデータ取得処理を呼び出します
                    await viewModel.fetchFollowedUsers()
                }
                // Viewが表示されたときに一度だけ実行される処理
                .onAppear {
                    // 画面表示時にフレンドデータを取得します
                    Task {
                        await viewModel.fetchFollowedUsers()
                    }
                }
            }
            .navigationTitle("Friends")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar) // ナビゲーションバーのカラースキームをダークに設定
        }
    }
}

// MARK: - UserRowView
/// フレンド一人ひとりの情報を表示するためのサブView
struct UserRowView: View {
    let user: UserProfile
    
    var body: some View {
        HStack(spacing: 15) {
            // --- ユーザーアイコン ---
            // AsyncImageを使ってURLから非同期で画像を読み込みます
            AsyncImage(url: URL(string: user.iconURL)) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                // 画像読み込み中に表示されるプレースホルダー
                Image(systemName: "person.circle.fill")
                    .resizable()
                    .foregroundColor(.gray)
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle()) // 円形に切り抜きます
            
            // --- ユーザー名とステータス ---
            VStack(alignment: .leading) {
                Text(user.displayName)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
            
                // 'lastUpdated'（タイマー終了時刻）が存在し、かつ未来の時刻であるかを確認
                if let activeUntil = user.lastUpdated, activeUntil.dateValue() > Date() {
                    // アクティブな場合は残り時間を表示
                    HStack(spacing: 4) {
                        Image(systemName: "hourglass")
                            .foregroundColor(.cyan)
                        // 新しく作成したFriendStatusCountdownViewを呼び出す
                        FriendStatusCountdownView(endTime: activeUntil.dateValue())
                            .font(.subheadline)
                            .foregroundColor(.cyan)
                    }
                } else {
                    // オフラインの場合
                    Text("Offline")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        // ※別途 Assets.xcassets で "cardBackground" という名前のColor Set定義が必要です
        .background(Color("cardBackground"))
        .cornerRadius(12)
        .padding(.horizontal)
    }
}


// MARK: - Preview
#if DEBUG
struct FriendsView_Previews: PreviewProvider {
    static var previews: some View {
        FriendsView()
            .preferredColorScheme(.dark)
    }
}
#endif
