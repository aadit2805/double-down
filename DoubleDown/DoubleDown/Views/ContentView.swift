import SwiftUI

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: Tab = .home

    enum Tab: String, CaseIterable {
        case home
        case bets
        case friends
        case profile

        var icon: String {
            switch self {
            case .home: return "house"
            case .bets: return "list.bullet"
            case .friends: return "person.2"
            case .profile: return "person"
            }
        }

        var selectedIcon: String {
            switch self {
            case .home: return "house.fill"
            case .bets: return "list.bullet"
            case .friends: return "person.2.fill"
            case .profile: return "person.fill"
            }
        }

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
        TabView(selection: $selectedTab) {
            NavigationStack {
                HomeView()
            }
            .tag(Tab.home)
            .tabItem {
                Label(Tab.home.title, systemImage: selectedTab == .home ? Tab.home.selectedIcon : Tab.home.icon)
            }

            NavigationStack {
                BetsView()
            }
            .tag(Tab.bets)
            .tabItem {
                Label(Tab.bets.title, systemImage: selectedTab == .bets ? Tab.bets.selectedIcon : Tab.bets.icon)
            }

            NavigationStack {
                FriendsView()
            }
            .tag(Tab.friends)
            .tabItem {
                Label(Tab.friends.title, systemImage: selectedTab == .friends ? Tab.friends.selectedIcon : Tab.friends.icon)
            }

            NavigationStack {
                ProfileView()
            }
            .tag(Tab.profile)
            .tabItem {
                Label(Tab.profile.title, systemImage: selectedTab == .profile ? Tab.profile.selectedIcon : Tab.profile.icon)
            }
        }
        .tint(Color.brand)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
}
