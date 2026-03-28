import SwiftUI

struct CreateGroupView: View {
    @ObservedObject var groupViewModel: GroupViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var description = ""
    @State private var selectedEmoji = "🔥"
    @State private var selectedColor = "3B82F6"
    @State private var maxMembers = 5
    @State private var isCreating = false

    let emojis = ["🔥","⚡️","🎯","🧘","💪","🌙","🚀","🎮","📚","🎵","🌿","❄️"]
    let colors = ["3B82F6","8B5CF6","EC4899","10B981","F59E0B","EF4444","06B6D4","84CC16"]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 24) {

                        // プレビュー
                        ZStack {
                            Circle()
                                .fill(Color(hex: selectedColor).opacity(0.2))
                                .frame(width: 80, height: 80)
                                .overlay(Circle().stroke(Color(hex: selectedColor).opacity(0.4), lineWidth: 1.5))
                            Text(selectedEmoji)
                                .font(.system(size: 36))
                        }
                        .padding(.top, 16)

                        // 絵文字選択
                        VStack(alignment: .leading, spacing: 8) {
                            Text("絵文字").font(.caption).fontWeight(.bold).foregroundColor(.gray)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 10) {
                                ForEach(emojis, id: \.self) { emoji in
                                    Button(action: { selectedEmoji = emoji }) {
                                        Text(emoji).font(.title2)
                                            .frame(width: 44, height: 44)
                                            .background(selectedEmoji == emoji ? Color.white.opacity(0.15) : Color.white.opacity(0.05))
                                            .cornerRadius(10)
                                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selectedEmoji == emoji ? Color.white : Color.clear, lineWidth: 1.5))
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // カラー選択
                        VStack(alignment: .leading, spacing: 8) {
                            Text("カラー").font(.caption).fontWeight(.bold).foregroundColor(.gray)
                            HStack(spacing: 12) {
                                ForEach(colors, id: \.self) { color in
                                    Button(action: { selectedColor = color }) {
                                        Circle()
                                            .fill(Color(hex: color))
                                            .frame(width: 32, height: 32)
                                            .overlay(Circle().stroke(Color.white, lineWidth: selectedColor == color ? 2.5 : 0))
                                            .scaleEffect(selectedColor == color ? 1.15 : 1.0)
                                            .animation(.spring(response: 0.2), value: selectedColor)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // 入力フィールド
                        VStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("グループ名").font(.caption).fontWeight(.bold).foregroundColor(.gray)
                                TextField("グループ名を入力", text: $name)
                                    .padding(12)
                                    .background(Color.white.opacity(0.07))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text("説明（任意）").font(.caption).fontWeight(.bold).foregroundColor(.gray)
                                TextField("グループの説明", text: $description)
                                    .padding(12)
                                    .background(Color.white.opacity(0.07))
                                    .cornerRadius(12)
                                    .foregroundColor(.white)
                            }
                            VStack(alignment: .leading, spacing: 8) {
                                Text("最大人数").font(.caption).fontWeight(.bold).foregroundColor(.gray)
                                HStack(spacing: 10) {
                                    ForEach([3,4,5], id: \.self) { n in
                                        Button(action: { maxMembers = n }) {
                                            Text("\(n)人")
                                                .font(.subheadline).fontWeight(.bold)
                                                .foregroundColor(maxMembers == n ? .black : .white)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 10)
                                                .background(maxMembers == n ? Color.white : Color.white.opacity(0.08))
                                                .cornerRadius(10)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // 作成ボタン
                        Button(action: create) {
                            HStack {
                                if isCreating { ProgressView().tint(.black) }
                                else { Text("グループを作成").font(.body).fontWeight(.bold).foregroundColor(.black) }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(name.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.white)
                            .clipShape(Capsule())
                        }
                        .disabled(isCreating || name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                }
            }
            .navigationTitle("グループを作成")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") { dismiss() }.foregroundColor(.white)
                }
            }
        }
    }

    private func create() {
        isCreating = true
        Task {
            await groupViewModel.createGroup(
                name: name.trimmingCharacters(in: .whitespaces),
                emoji: selectedEmoji,
                color: selectedColor,
                description: description.trimmingCharacters(in: .whitespaces),
                maxMembers: maxMembers
            )
            await MainActor.run {
                isCreating = false
                dismiss()
            }
        }
    }
}
