import SwiftUI

struct AvatarBuilderView: View {
    @Binding var config: AvatarConfig
    @Environment(\.dismiss) var dismiss
    var onSave: (AvatarConfig) -> Void

    @State private var draft: AvatarConfig
    @State private var selectedCategory = 0

    init(config: Binding<AvatarConfig>, onSave: @escaping (AvatarConfig) -> Void) {
        _config = config
        _draft = State(initialValue: config.wrappedValue)
        self.onSave = onSave
    }

    let categories = ["背景","肌色","髪型","髪色","目","眉","口","メガネ"]

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                VStack(spacing: 0) {
                    ZStack {
                        AvatarView(config: draft, size: 160)
                            .shadow(color: Color(hex: draft.bgColor).opacity(0.6), radius: 24)
                            .animation(.spring(response: 0.3), value: draft)
                    }
                    .frame(maxWidth: .infinity).frame(height: 220)
                    .background(Color.white.opacity(0.04))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(categories.indices, id: \.self) { i in
                                Button(action: { withAnimation(.spring()) { selectedCategory = i } }) {
                                    Text(categories[i])
                                        .font(.subheadline).fontWeight(selectedCategory == i ? .bold : .medium)
                                        .foregroundColor(selectedCategory == i ? .black : .white)
                                        .padding(.horizontal, 16).padding(.vertical, 8)
                                        .background(selectedCategory == i ? Color.white : Color.white.opacity(0.1))
                                        .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                    }

                    Divider().background(Color.white.opacity(0.08))
                    ScrollView { optionsView.padding(20) }
                }
            }
            .navigationTitle("アバターを作成")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("キャンセル") { dismiss() }.foregroundColor(.gray)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("保存") { config = draft; onSave(draft); dismiss() }
                        .fontWeight(.bold).foregroundColor(.white)
                }
            }
        }
    }

    @ViewBuilder
    var optionsView: some View {
        switch selectedCategory {
        case 0: colorGrid(colors: AvatarConfig.bgColors, selected: draft.bgColor) { draft.bgColor = $0 }
        case 1: colorGrid(colors: AvatarConfig.skinColors, selected: draft.skinColor) { draft.skinColor = $0 }
        case 2: styleGrid(options: AvatarConfig.hairStyles, labels: AvatarConfig.hairLabels, category: 2)
        case 3: colorGrid(colors: AvatarConfig.hairColors, selected: draft.hairColor) { draft.hairColor = $0 }
        case 4: styleGrid(options: AvatarConfig.eyeStyles, labels: AvatarConfig.eyeLabels, category: 4)
        case 5: styleGrid(options: AvatarConfig.browStyles, labels: AvatarConfig.browLabels, category: 5)
        case 6: styleGrid(options: AvatarConfig.mouthStyles, labels: AvatarConfig.mouthLabels, category: 6)
        case 7:
            Toggle(isOn: $draft.hasGlasses) {
                Label("メガネをかける", systemImage: "eyeglasses").foregroundColor(.white)
            }
            .tint(.indigo).padding()
            .background(Color.white.opacity(0.07)).cornerRadius(16)
        default: EmptyView()
        }
    }

    func colorGrid(colors: [String], selected: String, onSelect: @escaping (String) -> Void) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 16) {
            ForEach(colors, id: \.self) { color in
                Circle().fill(Color(hex: color)).frame(width: 56, height: 56)
                    .overlay(Circle().stroke(Color.white, lineWidth: selected == color ? 3 : 0))
                    .overlay(Image(systemName: "checkmark").foregroundColor(.white).fontWeight(.bold).opacity(selected == color ? 1 : 0))
                    .shadow(color: Color(hex: color).opacity(0.5), radius: 8)
                    .scaleEffect(selected == color ? 1.12 : 1.0)
                    .animation(.spring(response: 0.25), value: selected)
                    .onTapGesture { withAnimation { onSelect(color) } }
            }
        }
    }

    func styleGrid(options: [String], labels: [String], category: Int) -> some View {
        let columns = Array(repeating: GridItem(.flexible()), count: 3)
        return LazyVGrid(columns: columns, spacing: 14) {
            ForEach(Array(zip(options, labels)), id: \.0) { option, label in
                styleGridCell(option: option, label: label, category: category)
            }
        }
    }

    @ViewBuilder
    private func styleGridCell(option: String, label: String, category: Int) -> some View {
        let isSelected = selectedOption(category: category) == option
        VStack(spacing: 8) {
            AvatarView(config: previewConfig(option: option, category: category), size: 80)
            Text(label)
                .font(.caption)
                .fontWeight(isSelected ? .bold : .regular)
                .foregroundColor(.white)
        }
        .padding(10)
        .background(isSelected ? Color.white.opacity(0.15) : Color.white.opacity(0.04))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(isSelected ? Color.white : Color.white.opacity(0.08), lineWidth: 2))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .scaleEffect(isSelected ? 1.04 : 1.0)
        .animation(.spring(response: 0.25), value: isSelected)
        .onTapGesture { withAnimation { setOption(option, category: category) } }
    }

    func selectedOption(category: Int) -> String {
        switch category {
        case 2: return draft.hairStyle
        case 4: return draft.eyeStyle
        case 5: return draft.browStyle
        case 6: return draft.mouthStyle
        default: return ""
        }
    }

    func setOption(_ option: String, category: Int) {
        switch category {
        case 2: draft.hairStyle = option
        case 4: draft.eyeStyle = option
        case 5: draft.browStyle = option
        case 6: draft.mouthStyle = option
        default: break
        }
    }

    func previewConfig(option: String, category: Int) -> AvatarConfig {
        var c = draft
        switch category {
        case 2: c.hairStyle = option
        case 4: c.eyeStyle = option
        case 5: c.browStyle = option
        case 6: c.mouthStyle = option
        default: break
        }
        return c
    }
}
