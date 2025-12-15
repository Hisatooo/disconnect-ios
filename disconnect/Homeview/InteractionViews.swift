import SwiftUI
import Firebase
import FirebaseAuth
import FirebaseFirestore

// MARK: - Comment Model
// Models.swiftに変更を加えないため、ここにComment定義を追加
struct Comment: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    let postID: String
    let userID: String
    let body: String
    let commentDate: Timestamp
    
    // いいね数 (初期値0)
    var like: Int = 0
    
    // アプリ内で結合して使うためのプロパティ
    var author: UserProfile?
    
    enum CodingKeys: String, CodingKey {
        case id, postID, userID, body, commentDate
        case like // Firestoreのフィールドとマッピング
    }
}


// MARK: - アクションボタン
struct ActionButton: View {
    let iconName: String
    let count: Int
    let color: Color
    let action: () -> Void
    @State private var isPressed = false
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { action() }
        }) {
            HStack(spacing: 4) {
                Image(systemName: iconName).font(.system(size: 16)).scaleEffect(isPressed ? 1.2 : 1.0)
                if count > 0 { Text("\(count)").font(.caption) }
            }
            .foregroundColor(color)
        }
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in isPressed = true }.onEnded { _ in isPressed = false })
    }
}

// MARK: - いいねボタン
struct LikeButton: View {
    @Binding var isLiked: Bool
    @Binding var likeCount: Int
    let onToggle: () -> Void
    @State private var isAnimating = false
    var body: some View {
        Button(action: {
            isAnimating = true; onToggle()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { isAnimating = false }
        }) {
            HStack(spacing: 4) {
                ZStack {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .font(.system(size: 16)).foregroundColor(isLiked ? .red : .gray).scaleEffect(isAnimating ? 1.3 : 1.0)
                    if isAnimating && isLiked {
                        Image(systemName: "heart.fill").font(.system(size: 16)).foregroundColor(.red).scaleEffect(1.5).opacity(0).animation(.easeOut(duration: 0.5), value: isAnimating)
                    }
                }
                if likeCount > 0 { Text("\(likeCount)").font(.caption).foregroundColor(isLiked ? .red : .gray) }
            }
        }
    }
}
