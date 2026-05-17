import SwiftUI

enum MainTab: Int, CaseIterable, Identifiable {
    case play
    case achievements
    case settings

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .play: return "Home"
        case .achievements: return "Achievements"
        case .settings: return "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .play: return "house.fill"
        case .achievements: return "rosette"
        case .settings: return "gearshape.fill"
        }
    }
}

struct MainTabView: View {
    @State private var tab: MainTab = .play

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch tab {
                case .play:
                    NavigationStack {
                        HomeView()
                    }
                case .achievements:
                    NavigationStack {
                        AchievementsView()
                    }
                case .settings:
                    NavigationStack {
                        SettingsView()
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selected: $tab)
        }
        .background(AppChromeBackground().ignoresSafeArea())
    }
}

private struct CustomTabBar: View {
    @Binding var selected: MainTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(MainTab.allCases) { item in
                Button {
                    HapticKit.buttonTap()
                    withAnimation(.easeInOut(duration: 0.3)) {
                        selected = item
                    }
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 22, weight: .semibold))
                        Text(item.title)
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(selected == item ? Color.appTextPrimary : Color.appTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(
                                selected == item
                                    ? LinearGradient(
                                        colors: [Color.appPrimary, Color.appAccent.opacity(0.92)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                    : LinearGradient(
                                        colors: [Color.clear, Color.clear],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                            )
                    )
                    .scaleEffect(selected == item ? 1 : 0.95)
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityLabel(Text(item.title))
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 4)
        .background(
            LinearGradient(
                colors: [Color.appSurface.opacity(0.98), Color.appBackground.opacity(0.72)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.appBackground.opacity(0.24), radius: 9, x: 0, y: 5)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.appAccent.opacity(0.25))
                .frame(height: 1)
        }
    }
}
