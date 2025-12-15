import SwiftUI
import FirebaseFirestore
import FirebaseAuth

// MARK: - 検索ロジック (ViewModel)
@MainActor
class FriendsSearchViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var searchResult: UserProfile? // 検索で見つかったユーザーデータ
    @Published var isSearching = false
    @Published var errorMessage: String?
    
    // 画面遷移トリガー用のフラグ
    @Published var shouldNavigate = false
    
    private var db = Firestore.firestore()
    
    // IDでユーザーを検索する関数
    func searchUserByID() async {
        guard !searchText.isEmpty else { return }
        
        // 状態リセット
        isSearching = true
        errorMessage = nil
        searchResult = nil
        shouldNavigate = false
        
        let targetID = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            // usersコレクションからID (ドキュメントID) で直接取得
            let document = try await db.collection("users").document(targetID).getDocument()
            
            if document.exists {
                // 自分のIDだった場合の処理 (必要に応じて変更してください)
                if let currentUid = Auth.auth().currentUser?.uid, currentUid == targetID {
                    errorMessage = "自分のIDです"
                } else {
                    // ユーザーが見つかった場合
                    let user = try document.data(as: UserProfile.self)
                    self.searchResult = user
                    
                    // ▼▼▼ 修正: 検索成功時に遷移フラグを立てる ▼▼▼
                    self.shouldNavigate = true
                }
            } else {
                errorMessage = "ユーザーが見つかりませんでした"
            }
        } catch {
            print("Search error: \(error)")
            errorMessage = "検索中にエラーが発生しました"
        }
        
        isSearching = false
    }
}

// MARK: - 検索画面 UI
struct FriendsSearchView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = FriendsSearchViewModel()
    
    // 親のUIState (FriendsViewから継承される想定)
    @EnvironmentObject var uiState: UIStateModel
    
    var body: some View {
        ZStack {
            // 背景色
            Color.appBack.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 24) {
                
                // 1. ヘッダーエリア
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.white)
                            .font(.title2)
                    }
                    Text("ユーザー検索")
                        .font(.title3.weight(.bold))
                        .foregroundColor(.white)
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.top, 16)
                
                // 2. 検索バー
                HStack(spacing: 12) {
                    HStack(spacing: 0) {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.subtleGray)
                            .padding(.leading, 16)
                        
                        TextField("ユーザーIDを入力...", text: $viewModel.searchText)
                            .padding(.vertical, 16)
                            .padding(.horizontal, 12)
                            .foregroundColor(.white)
                            .tint(.white)
                            .autocapitalization(.none)
                            .submitLabel(.search)
                            .onSubmit {
                                Task { await viewModel.searchUserByID() }
                            }
                        
                        // クリアボタン
                        if !viewModel.searchText.isEmpty {
                            Button(action: { viewModel.searchText = "" }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.subtleGray)
                            }
                            .padding(.trailing, 16)
                        }
                    }
                    .background(Color.cardBackground)
                    .cornerRadius(.infinity)
                    
                    // 検索実行ボタン
                    Button(action: {
                        Task { await viewModel.searchUserByID() }
                    }) {
                        if viewModel.isSearching {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .black))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 16)
                                .background(Color.white)
                                .cornerRadius(.infinity)
                        } else {
                            Text("検索")
                                .fontWeight(.bold)
                                .foregroundColor(.black)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 16)
                                .background(Color.white)
                                .cornerRadius(.infinity)
                        }
                    }
                    .disabled(viewModel.searchText.isEmpty || viewModel.isSearching)
                }
                .padding(.horizontal)
                
                // 3. エラー表示など
                Spacer()
                
                if let error = viewModel.errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "person.slash.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.subtleGray)
                        Text(error)
                            .foregroundColor(.subtleGray)
                            .font(.headline)
                    }
                    Spacer()
                }
            }
        }
        .navigationBarHidden(true)
        
        // ▼▼▼ 修正: 検索成功時の自動遷移定義 ▼▼▼
        .navigationDestination(isPresented: $viewModel.shouldNavigate) {
            if let user = viewModel.searchResult {
                // 引数として検索したユーザーを渡してプロフィール画面へ
                FriendsProfileView(user: user)
                    .environmentObject(uiState) // 環境オブジェクトを渡す
            }
        }
    }
}

// プレビュー
#Preview {
    FriendsSearchView()
}
