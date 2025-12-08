import SwiftUI

// MARK: - 1. Tab Enum Definition
enum Tab: Int, CaseIterable, Identifiable {
    case home
    case friends
    case tuneout
    case messages
    case profile
    
    var id: Int { self.rawValue }
    
    var iconName: String {
        switch self {
        case .home: return "house.fill"
        case .friends: return "person.2.fill"
        case .tuneout: return "hourglass"
        case .messages: return "message.fill"
        case .profile: return "person.fill"
        }
    }
}

// MARK: - 2. Slack-Style Floating Dock (High Transparency)
struct LiquidGlassTabBar: View {
    @Binding var selectedTab: Tab
    var isSessionActive: Bool
    @Namespace private var animation
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases) { tab in
                Button(action: {
                    withAnimation(.snappy(duration: 0.3, extraBounce: 0.1)) {
                        selectedTab = tab
                    }
                }) {
                    ZStack {
                        // ▼ 選択時の背景
                        if selectedTab == tab {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white.opacity(0.15))
                                .matchedGeometryEffect(id: "ActiveTab", in: animation)
                                .frame(width: 44, height: 44)
                        }
                        
                        // ▼ アイコン
                        Image(systemName: getIconName(for: tab))
                            .font(.system(size: 20, weight: selectedTab == tab ? .bold : .medium))
                            .foregroundColor(selectedTab == tab ? .white : Color.white.opacity(0.7)) // グレーだと透けた時に見づらいので薄い白に変更
                            .scaleEffect(selectedTab == tab ? 1.05 : 1.0)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 55)
                    .contentShape(Rectangle())
                }
                .disabled(tab == .home && isSessionActive)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .background(
            // ▼ ここで透明度を調整しています
            ZStack {
                // 1. 素材を「ultraThin（極薄）」に変更
                Capsule()
                    .fill(.ultraThinMaterial)
                
                // 2. 黒色の重ね塗りを「0.6」から「0.15」まで大幅に下げる
                Capsule()
                    .fill(Color.black.opacity(0.15))
                
                // 3. 境界線も少し薄く
                Capsule()
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 4)
        )
        .padding(.horizontal, 40)
        .padding(.bottom, 10)
    }
    
    private func getIconName(for tab: Tab) -> String {
        if tab == .home && isSessionActive {
            return "moon.fill"
        }
        return tab.iconName
    }
}
