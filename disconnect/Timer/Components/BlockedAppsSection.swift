import SwiftUI
import FamilyControls
import ManagedSettings

struct BlockedAppsSection: View {
    @ObservedObject var screenTimeManager: ScreenTimeManager
    let onTapManage: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Blocked Apps")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                Spacer()
                let count = screenTimeManager.selection.applicationTokens.count +
                            screenTimeManager.selection.categoryTokens.count +
                            screenTimeManager.selection.webDomainTokens.count
                Text("\(count) selected")
                    .font(.caption)
                    .foregroundColor(Color.textSub)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if screenTimeManager.selection.applicationTokens.isEmpty &&
                        screenTimeManager.selection.categoryTokens.isEmpty &&
                        screenTimeManager.selection.webDomainTokens.isEmpty {
                        Text("No apps selected")
                            .font(.caption)
                            .foregroundColor(Color.textSub.opacity(0.5))
                            .padding(.vertical, 12)
                            .padding(.leading, 4)
                    } else {
                        ForEach(Array(screenTimeManager.selection.applicationTokens), id: \.self) { token in
                            Label(token)
                                .labelStyle(.iconOnly)
                                .scaleEffect(1.5)
                                .frame(width: 48, height: 48)
                                .background(Color(white: 0.2))
                                .cornerRadius(12)
                        }
                        ForEach(Array(screenTimeManager.selection.categoryTokens), id: \.self) { token in
                            Label(token)
                                .labelStyle(.iconOnly)
                                .scaleEffect(1.5)
                                .frame(width: 48, height: 48)
                                .background(Color(white: 0.2))
                                .cornerRadius(12)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            
            Divider()
                .background(Color.white.opacity(0.1))
                .padding(.horizontal, 16)
            
            Button(action: onTapManage) {
                HStack {
                    Text("Manage Apps")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color.textSub)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14))
                        .foregroundColor(Color.gray)
                }
                .padding(16)
                .contentShape(Rectangle())
            }
        }
        .background(Color(white: 0.11))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }
}