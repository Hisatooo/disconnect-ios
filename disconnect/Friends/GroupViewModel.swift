import Foundation
import FirebaseAuth
import FirebaseFirestore

@MainActor
class GroupViewModel: ObservableObject {
    @Published var myGroups: [UserGroup] = []
    @Published var isLoading = false

    private let db = Firestore.firestore()

    func fetchMyGroups() async {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        isLoading = true
        do {
            let snapshot = try await db.collection("groups")
                .whereField("memberUIDs", arrayContains: uid)
                .getDocuments()
            myGroups = try snapshot.documents.compactMap { try $0.data(as: UserGroup.self) }
        } catch {
            print("fetchMyGroups error: \(error)")
        }
        isLoading = false
    }

    func createGroup(name: String, emoji: String, color: String, description: String, maxMembers: Int) async -> UserGroup? {
        guard let uid = Auth.auth().currentUser?.uid else { return nil }
        let data: [String: Any] = [
            "name": name,
            "emoji": emoji,
            "color": color,
            "ownerUID": uid,
            "memberUIDs": [uid],
            "maxMembers": maxMembers,
            "streak": 0,
            "description": description,
            "createdAt": Timestamp(date: Date())
        ]
        do {
            let ref = try await db.collection("groups").addDocument(data: data)
            let doc = try await ref.getDocument()
            let group = try doc.data(as: UserGroup.self)
            await fetchMyGroups()
            return group
        } catch {
            print("createGroup error: \(error)")
            return nil
        }
    }

    func leaveGroup(_ group: UserGroup) async {
        guard let uid = Auth.auth().currentUser?.uid, let groupId = group.id else { return }
        do {
            try await db.collection("groups").document(groupId).updateData([
                "memberUIDs": FieldValue.arrayRemove([uid])
            ])
            await fetchMyGroups()
        } catch {
            print("leaveGroup error: \(error)")
        }
    }
}
