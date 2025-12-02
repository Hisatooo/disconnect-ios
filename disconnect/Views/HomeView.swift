import SwiftUI
import Firebase
import FirebaseFirestore
import FirebaseAuth
import FirebaseCore


// MARK: - Views
struct HomeView: View {
    // ViewModelを生成してViewに監視させる
    @StateObject private var viewModel = HomeViewModel()
    @State private var selectedTabIndex = 0
    @State private var isShowingSettings = false
    @State private var isShowingPostComposer = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            NavigationStack {
                VStack(spacing: 0) {
                    TopTabBarView(selectedTabIndex: $selectedTabIndex)
                    
                    TabView(selection: $selectedTabIndex) {
                        TimelineView(
                            posts: viewModel.recommendedPosts, // ViewModelのデータを渡す
                            viewModel: viewModel
                        ).tag(0)
                        
                        TimelineView(
                            posts: viewModel.followingPosts, // ViewModelのデータを渡す
                            viewModel: viewModel
                        ).tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
                .background(Color.appBackground.ignoresSafeArea())
                .navigationTitle("Home")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button(action: { isShowingSettings = true }) {
                            Image(systemName: "gearshape.fill")
                        }
                    }
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        // ▼ 変更点: NotificationViewを呼び出す
                        NavigationLink(destination: NotificationView()) {
                            Image(systemName: "bell")
                        }
                    }
                }
                .toolbarColorScheme(.dark, for: .navigationBar)
                // ▼ 変更点: SettingsViewをシートとして表示する
                .sheet(isPresented: $isShowingSettings) {
                    SettingsView()
                }
            }
            
            Button(action: {
                isShowingPostComposer = true
            }) {
                Image(systemName: "plus")
                    .font(.title.weight(.semibold))
                    .padding()
                    .background(LinearGradient(gradient: Gradient(colors: [.blue, .cyan]), startPoint: .topLeading, endPoint: .bottomTrailing))
                    .foregroundColor(.white)
                    .clipShape(Circle())
                    .shadow(color: .blue.opacity(0.5), radius: 10, y: 5)
            }
            .padding()
            .padding(.bottom, 60)
        }
        .sheet(isPresented: $isShowingPostComposer) {
            PostComposerView()
        }
    }
}

struct TimelineView: View {
    let posts: [Post]
    let viewModel: HomeViewModel
    
    var body: some View {
        if posts.isEmpty {
            VStack {
                Spacer()
                // ProgressViewなどを表示しても良い
                Text("投稿はまだありません")
                    .foregroundColor(.gray)
                Spacer()
            }
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(posts) { post in
                        PostRowView(post: post)
                        Divider().background(Color.gray.opacity(0.5))
                    }
                }
                .padding(.bottom, 80)
            }
            // Pull-to-Refreshでデータを再取得
            .refreshable {
                await viewModel.fetchAllData()
            }
        }
    }
}

// 投稿一行分のViewを更新
struct PostRowView: View {
    let post: Post
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // プロフィール画像（ダミー）
            // author.profileImageURLなどを使ってAsyncImageで表示することを想定
            Image(systemName: "person.circle.fill")
                .font(.largeTitle)
                .foregroundColor(.white)
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    // 投稿者名。authorがまだ読み込まれていない場合も考慮
                    Text(post.author?.display_name ?? "読み込み中...")
                        .fontWeight(.bold)
                    
                    // 投稿からの経過時間
                    // ▼▼▼ 修正点 1 ▼▼▼
                    Text("・\(post.postDate.dateValue(), style: .relative) ago")
                        .foregroundColor(.gray)
                }
                // 投稿本文
                // ▼▼▼ 修正点 2 ▼▼▼
                Text(post.body)
            }
        }
        .foregroundColor(.white)
        .padding()
    }
}

// 以下のViewは変更なし
struct TopTabBarView: View {
    @Binding var selectedTabIndex: Int
    let tabs = ["おすすめ", "フォロー中"]
    @Namespace private var animation

    var body: some View {
        HStack {
            ForEach(tabs.indices, id: \.self) { index in
                Button(action: {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
                        selectedTabIndex = index
                    }
                }) {
                    VStack(spacing: 8) {
                        Text(tabs[index])
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(selectedTabIndex == index ? .white : .gray)

                        if selectedTabIndex == index {
                            Color.white
                                .frame(height: 2)
                                .matchedGeometryEffect(id: "underline", in: animation)
                        } else {
                            Color.clear.frame(height: 2)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.top, 8)
        .background(Color.appBackground)
    }
}


struct PostComposerView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationStack {
            VStack {
                Text("新規投稿画面")
                    .navigationTitle("作成")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarLeading) {
                            Button("キャンセル") {
                                dismiss()
                            }
                        }
                    }
            }
        }
    }
}

// MARK: - Extensions
extension Color {
    static let appBackground = Color.black // 真っ黒に変更済み
}

// ご提示いただいたコード
extension Collection {
    func chunks(ofCount count: Int) -> [SubSequence] {
        var chunks: [SubSequence] = []
        var startIndex = self.startIndex
        while startIndex < self.endIndex {
            let endIndex = self.index(startIndex, offsetBy: count, limitedBy: self.endIndex) ?? self.endIndex
            chunks.append(self[startIndex..<endIndex])
            startIndex = endIndex
        }
        return chunks
    }
}

// MARK: - Preview
struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        HomeView()
            .preferredColorScheme(.dark)
    }
}
