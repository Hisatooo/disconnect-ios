import SwiftUI
import Firebase
import FirebaseFirestore
import FirebaseAuth
import FirebaseCore


// MARK: - Models
// Firestoreの"users"コレクションのドキュメントに対応するモデル
struct User: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var userName: String
    var profileImageURL: String? // プロフィール画像のURLなどを想定
    
    // Firestoreのフィールド名とSwiftのプロパティ名が違う場合はCodingKeysでマッピング
    // enum CodingKeys: String, CodingKey {
    //     case userName = "user_name"
    //     case profileImageURL = "profile_image_url"
    // }
}

// Firestoreの"posts"コレクションのドキュメントに対応するモデル
struct Post: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var text: String
    var userID: String
    
    // ViewModelの order(by: "Posts") に合わせるため。もし実際のフィールド名が'timestamp'等であれば修正してください。
    var Posts: Timestamp
    
    // Firestoreからデコードされた後、ViewModelでユーザー情報を格納するためのプロパティ
    // Codableの対象から外す
    var author: User?
    
    enum CodingKeys: String, CodingKey {
        case id
        case text
        case userID
        case Posts
        // 'author'は含めない
    }
}


// MARK: - ViewModel (ご提示いただいたコード)

@MainActor
class HomeViewModel: ObservableObject {
    @Published var recommendedPosts: [Post] = []
    @Published var followingPosts: [Post] = []
    
    private var db = Firestore.firestore()

    init() {
        Task {
            await fetchAllData()
        }
    }

    func fetchAllData() async {
        // おすすめ投稿とフォロー中投稿の取得を並列で実行
        async let recommended: () = fetchRecommendedPosts()
        async let following: () = fetchFollowingPosts()
        _ = await [recommended, following]
    }

    private func fetchRecommendedPosts() async {
        do {
            let snapshot = try await db.collection("posts")
                                      .order(by: "Posts", descending: true)
                                      .limit(to: 20)
                                      .getDocuments()
            
            // ドキュメントをPostオブジェクトにデコード
            var posts = try snapshot.documents.compactMap {
                try $0.data(as: Post.self)
            }
            
            // 投稿に対応するユーザー情報を取得
            let users = await fetchUsers(for: posts)
            // ユーザーIDをキーにした辞書を作成して、効率的にユーザーを検索できるようにする
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in user.id.map { ($0, user) } })
            
            // 各投稿に著者情報を紐付け
            for i in 0..<posts.count {
                posts[i].author = userMap[posts[i].userID]
            }

            self.recommendedPosts = posts
            print("✅ [おすすめ] ポストの受信完了。件数: \(posts.count)件")
            
        } catch {
            print("🚨 DEBUG: おすすめ投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
    private func fetchFollowingPosts() async {
        guard let currentUserID = Auth.auth().currentUser?.uid else { return }
        
        do {
            // フォロー中のユーザーIDリストを取得
            let friendIDsSnapshot = try await db.collection("users").document(currentUserID).collection("friends").getDocuments()
            var idsToFetch = friendIDsSnapshot.documents.map { $0.documentID }
            idsToFetch.append(currentUserID) // 自分の投稿も表示に含める
            
            guard !idsToFetch.isEmpty else {
                self.followingPosts = []
                return
            }
            
            // フォロー中ユーザーと自分の投稿を取得
            let snapshot = try await db.collection("posts")
                                      .whereField("userID", in: idsToFetch)
                                      .order(by: "Posts", descending: true)
                                      .getDocuments()
            
            var posts = try snapshot.documents.compactMap {
                try $0.data(as: Post.self)
            }

            let users = await fetchUsers(for: posts)
            let userMap = Dictionary(uniqueKeysWithValues: users.compactMap { user in user.id.map { ($0, user) } })
            
            for i in 0..<posts.count {
                posts[i].author = userMap[posts[i].userID]
            }
            
            self.followingPosts = posts
            print("✅ [フォロー中] ポストの受信完了。件数: \(posts.count)件")

        } catch {
            print("🚨 DEBUG: フォロー中投稿の取得エラー: \(error.localizedDescription)")
        }
    }
    
    private func fetchUsers(for posts: [Post]) async -> [User] {
        guard !posts.isEmpty else { return [] }
        // 重複を除いたユーザーIDのリストを作成
        let userIDs = Set(posts.map { $0.userID })
        
        do {
            // Firestoreの'in'クエリは一度に30個までの要素しか受け付けないため、IDを分割する
            let chunks = userIDs.chunks(ofCount: 30)
            var fetchedUsers: [User] = []
            
            for chunk in chunks {
                let usersSnapshot = try await db.collection("users").whereField(FieldPath.documentID(), in: Array(chunk)).getDocuments()
                let users = try usersSnapshot.documents.compactMap {
                    try $0.data(as: User.self)
                }
                fetchedUsers.append(contentsOf: users)
            }
            return fetchedUsers
        } catch {
            print("🚨 DEBUG: ユーザー情報の取得エラー: \(error.localizedDescription)")
            return []
        }
    }
}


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
                        NavigationLink(destination: Text("Notification View")) {
                            Image(systemName: "bell")
                        }
                    }
                }
                .toolbarColorScheme(.dark, for: .navigationBar)
                .sheet(isPresented: $isShowingSettings) {
                    Text("Settings View")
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
                    Text(post.author?.userName ?? "読み込み中...")
                        .fontWeight(.bold)
                    
                    // 投稿からの経過時間
                    Text("・\(post.Posts.dateValue(), style: .relative) ago")
                        .foregroundColor(.gray)
                }
                // 投稿本文
                Text(post.text)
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
