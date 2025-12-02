import SwiftUI

struct MessageNotificationRow: View {
    let user: UserProfile // User -> UserProfile
    let message: String
    
    var body: some View {
        HStack {
            // 画像読み込み (AsyncImageなどを想定)
            AsyncImage(url: URL(string: user.icon_url)) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Image(systemName: "person.fill")
            }
            .frame(width: 40, height: 40)
            .clipShape(Circle())
            
            VStack(alignment: .leading) {
                Text(user.display_name) // userName -> display_name
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .lineLimit(2)
            }
            Spacer()
        }
        .padding()
    }
}

struct FollowNotificationRow: View {
    let user: UserProfile
    let isFollowed: Bool
    
    var body: some View {
        HStack {
            Text("\(user.display_name)さんがあなたをフォローしました")
            Spacer()
        }
        .padding()
    }
}

struct SystemNotificationRow: View {
    let title: String
    let message: String
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title).font(.headline)
            Text(message).font(.caption)
        }
        .padding()
    }
}

struct LikeNotificationRow: View {
    let user: UserProfile
    let postPreview: String
    
    var body: some View {
        HStack {
            Text("\(user.display_name)さんが「\(postPreview)」にいいねしました")
        }
        .padding()
    }
}

struct CommentNotificationRow: View {
    let user: UserProfile
    let comment: String
    
    var body: some View {
        HStack {
            Text("\(user.display_name)さんがコメント: \(comment)")
        }
        .padding()
    }
}

// Preview内のDummyDataエラーは、一旦コメントアウトしてエラーを消します
// struct NotificationRowTemplates_Previews: PreviewProvider { ... }
