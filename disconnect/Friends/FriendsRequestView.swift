import Foundation
import FirebaseAuth
import FirebaseFirestore
import SwiftUI

// MARK: - View (UI)
struct FriendsRequestView: View {
    @StateObject private var viewModel = FriendsRequestViewModel()
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            // 背景色 (アプリ共通の黒背景)
            Color.black.edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // --- ヘッダー ---
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                    }
                    Spacer()
                    Text("Friend Requests")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Spacer()
                    // レイアウト調整用のダミー
                    Image(systemName: "chevron.left").font(.title2).opacity(0).padding()
                }
                .background(Color.black.opacity(0.8))
                
                // --- リスト表示 ---
                if viewModel.isLoading {
                    Spacer()
                    ProgressView().tint(.white).scaleEffect(1.5)
                    Spacer()
                    
                } else if viewModel.requestingUsers.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "person.crop.circle.badge.questionmark")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("No pending requests")
                            .font(.headline)
                            .foregroundColor(.gray)
                    }
                    Spacer()
                    
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(viewModel.requestingUsers, id: \.id) { user in
                                RequestRowView(user: user, viewModel: viewModel)
                            }
                        }
                        .padding()
                    }
                }
            }
        }
        .onAppear {
            viewModel.fetchFriendRequests()
        }
    }
}

// MARK: - リクエスト行のデザイン
struct RequestRowView: View {
    let user: UserProfile
    @ObservedObject var viewModel: FriendsRequestViewModel
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            
            // 1. アイコン
            AsyncImage(url: URL(string: user.icon_url)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    Circle().fill(Color.gray.opacity(0.3))
                        .overlay(Image(systemName: "person.fill").foregroundColor(.white))
                }
            }
            .frame(width: 50, height: 50)
            .clipShape(Circle())
            
            // 2. 名前と自己紹介
            VStack(alignment: .leading, spacing: 4) {
                Text(user.display_name)
                    .font(.headline)
                    .foregroundColor(.white)
                
                if let bio = user.bio, !bio.isEmpty {
                    Text(bio)
                        .font(.caption)
                        .foregroundColor(.gray)
                        .lineLimit(2)
                }
                
                // 3. アクションボタン (承認 / 削除)
                HStack(spacing: 12) {
                    // 承認ボタン
                    Button(action: {
                        viewModel.acceptRequest(user: user)
                    }) {
                        Text("Confirm")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 20)
                            .background(Color.blue)
                            .cornerRadius(8)
                    }
                    
                    // 削除ボタン
                    Button(action: {
                        viewModel.declineRequest(user: user)
                    }) {
                        Text("Delete")
                            .font(.subheadline.weight(.bold))
                            .foregroundColor(.white) // または .gray
                            .padding(.vertical, 8)
                            .padding(.horizontal, 20)
                            .background(Color.white.opacity(0.15))
                            .cornerRadius(8)
                    }
                }
                .padding(.top, 4)
            }
            
            Spacer()
        }
        .padding()
        .background(Color(hex: "1C1C1E")) // カード背景色
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}

// プレビュー
#Preview {
    FriendsRequestView()
}
