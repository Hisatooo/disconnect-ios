import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct GroupDetailView: View {
    let group: UserGroup
    @ObservedObject var groupViewModel: GroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var members: [UserProfile] = []
    @State private var showLeaveConfirm = false

    var isOwner: Bool { group.ownerUID == Auth.auth().currentUser?.uid }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {

                    // ヘッダー
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: group.color).opacity(0.2))
                                .frame(width: 80, height: 80)
                                .overlay(Circle().stroke(Color(hex: group.color).opacity(0.5), lineWidth: 1.5))
                            Text(group.emoji).font(.system(size: 36))
                        }
                        Text(group.name)
                            .font(.title2).fontWeight(.black).foregroundColor(.white)
                        HStack(spacing: 12) {
                            Text("\(group.memberUIDs.count)/\(group.maxMembers)人")
                                .font(.caption).foregroundColor(.gray)
                            if group.streak > 0 {
                                Text("🔥 \(group.streak)日連続")
                                    .font(.caption).fontWeight(.bold).foregroundColor(.orange)
                            }
                        }
                        if !group.description.isEmpty {
                            Text(group.description)
                                .font(.subheadline).foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.top, 20)

                    // メンバーリスト
                    VStack(alignment: .leading, spacing: 0) {
                        Text("メンバー")
                            .font(.caption).fontWeight(.bold).foregroundColor(.gray)
                            .padding(.horizontal, 16).padding(.bottom, 8)
                        ForEach(members) { member in
                            HStack(spacing: 12) {
                                AsyncImage(url: URL(string: member.icon_url)) { img in
                                        img.resizable().scaledToFill()
                                    } placeholder: { Circle().fill(Color.gray.opacity(0.3)) }
                                    .frame(width: 44, height: 44).clipShape(Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 4) {
                                        Text(member.display_name)
                                            .fontWeight(.semibold).foregroundColor(.white)
                                        if member.id == group.ownerUID {
                                            Text("オーナー")
                                                .font(.caption2).fontWeight(.bold)
                                                .foregroundColor(Color(hex: group.color))
                                                .padding(.horizontal, 6).padding(.vertical, 2)
                                                .background(Color(hex: group.color).opacity(0.15))
                                                .cornerRadius(6)
                                        }
                                    }
                                }
                                Spacer()
                            }
                            .padding(.horizontal, 16).padding(.vertical, 10)
                            Divider().background(Color.gray.opacity(0.2)).padding(.leading, 72)
                        }
                    }
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(16)
                    .padding(.horizontal, 16)

                    // グループデトックスボタン
                    Button(action: {}) {
                        HStack {
                            Image(systemName: "timer")
                            Text("グループデトックスを開始")
                                .fontWeight(.bold)
                        }
                        .foregroundColor(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color(hex: group.color))
                        .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16)

                    // 退出ボタン
                    if !isOwner {
                        Button(action: { showLeaveConfirm = true }) {
                            Text("グループを退出")
                                .font(.subheadline).fontWeight(.semibold)
                                .foregroundColor(.red)
                                .padding(.vertical, 8)
                        }
                    }

                    Color.clear.frame(height: 40)
                }
            }
        }
        .navigationTitle(group.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task { await fetchMembers() }
        .alert("グループを退出しますか？", isPresented: $showLeaveConfirm) {
            Button("退出", role: .destructive) {
                Task {
                    await groupViewModel.leaveGroup(group)
                    dismiss()
                }
            }
            Button("キャンセル", role: .cancel) {}
        }
    }

    private func fetchMembers() async {
        let db = Firestore.firestore()
        var fetched: [UserProfile] = []
        for uid in group.memberUIDs {
            if let doc = try? await db.collection("users").document(uid).getDocument(),
               let profile = try? doc.data(as: UserProfile.self) {
                fetched.append(profile)
            }
        }
        members = fetched
    }
}
