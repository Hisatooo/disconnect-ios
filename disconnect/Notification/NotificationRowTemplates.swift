import SwiftUI

// MARK: - メッセージ通知のUI雛形
struct MessageNotificationRow: View {
    let user: User
    let message: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: user.profileImageURL ?? "person.circle.fill")
                .font(.title)
                .frame(width: 50, height: 50)
                .foregroundStyle(.cyan)
            
            VStack(alignment: .leading) {
                Text("\(user.userName)さんからのメッセージ")
                    .fontWeight(.bold)
                Text(message)
                    .font(.subheadline)
                    .lineLimit(2)
                    .foregroundStyle(.gray)
            }
            Spacer()
        }
        .padding()
    }
}

// MARK: - フォロー通知のUI雛形
struct FollowNotificationRow: View {
    let user: User
    @State var isFollowed: Bool
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: user.profileImageURL ?? "person.circle.fill")
                .font(.title)
                .frame(width: 50, height: 50)
                .foregroundStyle(.blue)
            
            Text("\(user.userName)さんにフォローされました。")
                .lineLimit(2)
            
            Spacer()
            
            Button(action: {
                isFollowed.toggle()
            }) {
                Text(isFollowed ? "フォロー中" : "フォロー")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(isFollowed ? Color.gray.opacity(0.3) : Color.blue)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
            }
        }
        .padding()
    }
}

// MARK: - 運営からの通知のUI雛形
struct SystemNotificationRow: View {
    let title: String
    let message: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "megaphone.fill")
                .font(.title)
                .frame(width: 50, height: 50)
                .foregroundStyle(.orange)
            
            VStack(alignment: .leading) {
                Text(title)
                    .fontWeight(.bold)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.gray)
            }
            Spacer()
        }
        .padding()
    }
}

// MARK: - いいねの通知のUI雛形
struct LikeNotificationRow: View {
    let user: User
    let postPreview: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "heart.fill")
                .font(.title)
                .frame(width: 50, height: 50)
                .foregroundStyle(.pink)
            
            VStack(alignment: .leading) {
                Text("\(Text(user.userName).fontWeight(.bold))さんがあなたの投稿に「いいね！」しました。")
                Text("投稿: \(postPreview)")
                    .font(.subheadline)
                    .lineLimit(1)
                    .foregroundStyle(.gray)
            }
            Spacer()
        }
        .padding()
    }
}

// MARK: - コメントの通知のUI雛形
struct CommentNotificationRow: View {
    let user: User
    let comment: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "bubble.left.fill")
                .font(.title)
                .frame(width: 50, height: 50)
                .foregroundStyle(.green)
            
            VStack(alignment: .leading) {
                Text("\(Text(user.userName).fontWeight(.bold))さんからのコメント")
                Text(comment)
                    .font(.subheadline)
                    .lineLimit(2)
                    .padding(8)
                    .background(Color.gray.opacity(0.2))
                    .cornerRadius(8)
            }
            Spacer()
        }
        .padding()
    }
}


// MARK: - Previews
#Preview {
    VStack(alignment: .leading, spacing: 0) {
        MessageNotificationRow(user: DummyData.user1, message: "こんにちは！お元気ですか？")
        Divider()
        FollowNotificationRow(user: DummyData.user2, isFollowed: false)
        Divider()
        SystemNotificationRow(title: "お知らせ", message: "メンテナンスが完了しました。")
        Divider()
        LikeNotificationRow(user: DummyData.user3, postPreview: "新しいガジェットのレビュー")
        Divider()
        CommentNotificationRow(user: DummyData.user1, comment: "すごく分かりやすいです！")
    }
    .preferredColorScheme(.dark)
}
