import SwiftUI

struct GroupsListView: View {
    @ObservedObject var groupViewModel: GroupViewModel
    @Binding var showCreateGroup: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // ヘッダー
            HStack {
                Text("マイグループ")
                    .font(.title3).fontWeight(.bold).foregroundColor(.white)
                Spacer()
                Button(action: { showCreateGroup = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("作成")
                    }
                    .font(.subheadline).fontWeight(.bold)
                    .foregroundColor(.black)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Color.white)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal)

            if groupViewModel.isLoading {
                HStack { Spacer(); ProgressView().tint(.white); Spacer() }
                    .padding(.top, 40)
            } else if groupViewModel.myGroups.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.3").font(.system(size: 40)).foregroundColor(.gray)
                    Text("グループはまだありません").foregroundColor(.gray)
                    Button(action: { showCreateGroup = true }) {
                        Text("グループを作成する")
                            .font(.subheadline).fontWeight(.bold)
                            .foregroundColor(.black)
                            .padding(.horizontal, 20).padding(.vertical, 10)
                            .background(Color.white).clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity).padding(.top, 40)
            } else {
                ForEach(groupViewModel.myGroups) { group in
                    NavigationLink(destination: GroupDetailView(group: group, groupViewModel: groupViewModel)) {
                        GroupRowCard(group: group)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                }
            }
        }
    }
}

struct GroupRowCard: View {
    let group: UserGroup
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(hex: group.color).opacity(0.2))
                    .frame(width: 52, height: 52)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color(hex: group.color).opacity(0.4), lineWidth: 1))
                Text(group.emoji).font(.title2)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(group.name)
                    .font(.headline).fontWeight(.bold).foregroundColor(.white)
                HStack(spacing: 8) {
                    Text("\(group.memberUIDs.count)/\(group.maxMembers)人")
                        .font(.caption).foregroundColor(.gray)
                    if group.streak > 0 {
                        Text("🔥 \(group.streak)日")
                            .font(.caption).fontWeight(.bold).foregroundColor(.orange)
                    }
                    if !group.description.isEmpty {
                        Text(group.description)
                            .font(.caption).foregroundColor(.gray).lineLimit(1)
                    }
                }
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundColor(.gray)
        }
        .padding(14)
        .background(Color(red: 28/255, green: 28/255, blue: 30/255))
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
}
