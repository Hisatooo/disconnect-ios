import SwiftUI

// MARK: - Enum for Tab Items
enum Tab: Int, Identifiable {
    case home, friends, tuneout, messages, profile
    var id: Int { self.rawValue }
}

// MARK: - Custom Tab Bar View
struct CustomTabBar: View {
    @Binding var selectedTab: Tab
    @Binding var isSessionActive: Bool

    var body: some View {
        HStack {
            TabBarButton(
                icon: isSessionActive ? "moon.fill" : "house.fill",
                label: "Home",
                isSelected: selectedTab == .home,
                isDisabled: isSessionActive
            ) {
                selectedTab = .home
            }
            
            TabBarButton(icon: "person.2.fill", label: "Friends", isSelected: selectedTab == .friends) {
                selectedTab = .friends
            }

            // Special TuneOut Button
            Button(action: { selectedTab = .tuneout }) {
                ZStack {
                    Circle()
                        .fill(selectedTab == .tuneout ? Color.blue : Color.clear)
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: "hourglass")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundColor(.white)
                }
            }
            .scaleEffect(selectedTab == .tuneout ? 1.1 : 1.0)
            .offset(y: selectedTab == .tuneout ? -10 : 0)
            
            TabBarButton(icon: "message.fill", label: "Messages", isSelected: selectedTab == .messages) {
                selectedTab = .messages
            }
            
            TabBarButton(icon: "person.fill", label: "Profile", isSelected: selectedTab == .profile) {
                selectedTab = .profile
            }
        }
        .padding(.horizontal)
        .frame(height: 80)
        .background(.thinMaterial)
        .cornerRadius(40)
        .padding(.horizontal, 24)
        .padding(.bottom, 5)
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: selectedTab)
    }
}

// MARK: - Reusable Tab Bar Button
struct TabBarButton: View {
    let icon: String
    let label: String
    let isSelected: Bool
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                // Text(label).font(.caption2) // Optional: Add labels if desired
            }
            .foregroundColor(isSelected ? .white : .gray)
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1.0)
        .frame(maxWidth: .infinity)
    }
}


