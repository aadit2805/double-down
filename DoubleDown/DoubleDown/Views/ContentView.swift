import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: Tab = .home
    @Namespace private var tabNamespace

    enum Tab: String, CaseIterable {
        case home = "house"
        case bets = "flame"
        case friends = "person.2"
        case profile = "person.circle"

        var title: String {
            switch self {
            case .home: return "Home"
            case .bets: return "Bets"
            case .friends: return "Friends"
            case .profile: return "Profile"
            }
        }
    }

    var body: some View {
        ZStack {
            // Dynamic gradient background
            backgroundGradient
                .ignoresSafeArea()

            // Main content
            VStack(spacing: 0) {
                // Content area
                TabView(selection: $selectedTab) {
                    HomeView()
                        .tag(Tab.home)

                    BetsView()
                        .tag(Tab.bets)

                    FriendsView()
                        .tag(Tab.friends)

                    ProfileView()
                        .tag(Tab.profile)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Custom tab bar with Liquid Glass
                customTabBar
            }
        }
    }

    // MARK: - Background
    private var backgroundGradient: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    Color(red: 0.1, green: 0.05, blue: 0.2),
                    Color(red: 0.05, green: 0.1, blue: 0.15)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Animated orbs for visual interest
            Circle()
                .fill(Color.purple.opacity(0.3))
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: -100, y: -200)

            Circle()
                .fill(Color.blue.opacity(0.2))
                .frame(width: 250, height: 250)
                .blur(radius: 60)
                .offset(x: 150, y: 100)

            Circle()
                .fill(Color.teal.opacity(0.15))
                .frame(width: 200, height: 200)
                .blur(radius: 50)
                .offset(x: -50, y: 300)
        }
    }

    // MARK: - Custom Tab Bar
    private var customTabBar: some View {
        GlassEffectContainer {
            HStack(spacing: 0) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    tabButton(for: tab)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
            .glassEffect(.regular.tint(.purple.opacity(0.3)), in: .capsule)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    private func tabButton(for tab: Tab) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.3)) {
                selectedTab = tab
            }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: selectedTab == tab ? "\(tab.rawValue).fill" : tab.rawValue)
                    .font(.system(size: 22, weight: .medium))
                    .symbolEffect(.bounce, value: selectedTab == tab)

                Text(tab.title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundStyle(selectedTab == tab ? .white : .white.opacity(0.5))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background {
                if selectedTab == tab {
                    Capsule()
                        .fill(.white.opacity(0.15))
                        .matchedGeometryEffect(id: "selectedTab", in: tabNamespace)
                }
            }
        }
        .buttonStyle(.plain)
        .glassEffectID(tab.rawValue, in: tabNamespace)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
