import SwiftUI

struct FriendsView: View {
    @EnvironmentObject var appState: AppState
    @State private var showAddFriend = false
    @State private var searchText = ""

    var filteredFriends: [Friend] {
        if searchText.isEmpty {
            return appState.friends
        }
        return appState.friends.filter {
            $0.user.name.localizedCaseInsensitiveContains(searchText) ||
            $0.user.username.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                headerSection

                // Search bar
                searchSection

                // Friends list
                friendsListSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showAddFriend) {
            AddFriendView()
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Friends")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("\(appState.friends.count) betting buddies")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            Button {
                showAddFriend = true
            } label: {
                Image(systemName: "person.badge.plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
            }
            .glassEffect(.regular.tint(.purple.opacity(0.3)).interactive(), in: .circle)
        }
    }

    // MARK: - Search
    private var searchSection: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.5))

            TextField("Search friends...", text: $searchText)
                .font(.system(size: 16))
                .foregroundStyle(.white)
                .tint(.purple)

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.white.opacity(0.5))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .glassEffect(.regular.tint(.white.opacity(0.1)), in: .capsule)
    }

    // MARK: - Friends List
    private var friendsListSection: some View {
        VStack(spacing: 12) {
            if filteredFriends.isEmpty {
                emptyStateView
            } else {
                GlassEffectContainer {
                    VStack(spacing: 0) {
                        ForEach(Array(filteredFriends.enumerated()), id: \.element.id) { index, friend in
                            FriendRow(friend: friend)

                            if index < filteredFriends.count - 1 {
                                Divider()
                                    .background(.white.opacity(0.1))
                                    .padding(.horizontal, 16)
                            }
                        }
                    }
                    .glassEffect(.regular.tint(.purple.opacity(0.1)), in: RoundedRectangle(cornerRadius: 24))
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.2")
                .font(.system(size: 48))
                .foregroundStyle(.white.opacity(0.3))

            Text(searchText.isEmpty ? "No friends yet" : "No matches found")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))

            if searchText.isEmpty {
                Button {
                    showAddFriend = true
                } label: {
                    Text("Add a friend")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                }
                .glassEffect(.regular.tint(.purple.opacity(0.3)).interactive(), in: .capsule)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .glassEffect(.regular.tint(.white.opacity(0.05)), in: RoundedRectangle(cornerRadius: 24))
    }
}

// MARK: - Friend Row
struct FriendRow: View {
    @EnvironmentObject var appState: AppState
    let friend: Friend
    @State private var showBetSheet = false

    var tally: Tally? {
        appState.getTally(with: friend.user.id)
    }

    var record: String {
        guard let tally = tally, let currentUser = appState.currentUser else { return "0-0" }
        let wins = tally.winsFor(userId: currentUser.id)
        let losses = tally.user1Id == currentUser.id ? tally.user2Wins : tally.user1Wins
        return "\(wins)-\(losses)"
    }

    var earnings: Double {
        guard let tally = tally, let currentUser = appState.currentUser else { return 0 }
        return tally.earningsFor(userId: currentUser.id)
    }

    var body: some View {
        Button {
            showBetSheet = true
        } label: {
            HStack(spacing: 14) {
                AvatarView(emoji: friend.user.avatarEmoji, color: friend.user.color, size: 50)

                VStack(alignment: .leading, spacing: 4) {
                    Text(friend.user.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)

                    Text("@\(friend.user.username)")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(record)
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)

                    Text(formatEarnings(earnings))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(earnings >= 0 ? .green : .red)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .padding(16)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showBetSheet) {
            FriendDetailView(friend: friend)
        }
    }

    private func formatEarnings(_ amount: Double) -> String {
        if amount >= 0 {
            return "+$\(String(format: "%.0f", amount))"
        } else {
            return "-$\(String(format: "%.0f", abs(amount)))"
        }
    }
}

// MARK: - Friend Detail View
struct FriendDetailView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    let friend: Friend
    @State private var showCreateBet = false

    var betHistory: [Bet] {
        appState.getBets(with: friend.user.id)
            .sorted { $0.createdAt > $1.createdAt }
    }

    var tally: Tally? {
        appState.getTally(with: friend.user.id)
    }

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    friend.user.color.opacity(0.3),
                    Color(red: 0.05, green: 0.1, blue: 0.15)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    // Close button
                    HStack {
                        Spacer()
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(width: 32, height: 32)
                        }
                        .glassEffect(.regular.tint(.white.opacity(0.1)).interactive(), in: .circle)
                    }

                    // Profile header
                    profileHeader

                    // Stats
                    statsSection

                    // Challenge button
                    challengeButton

                    // Bet history
                    historySection
                }
                .padding(24)
            }
        }
        .sheet(isPresented: $showCreateBet) {
            CreateBetView(preselectedFriend: friend)
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 16) {
            AvatarView(emoji: friend.user.avatarEmoji, color: friend.user.color, size: 100)

            VStack(spacing: 4) {
                Text(friend.user.name)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("@\(friend.user.username)")
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
    }

    private var statsSection: some View {
        GlassEffectContainer {
            HStack(spacing: 0) {
                statItem(
                    title: "Your Wins",
                    value: "\(tally?.winsFor(userId: appState.currentUser?.id ?? UUID()) ?? 0)",
                    color: .green
                )

                Divider()
                    .frame(height: 40)
                    .background(.white.opacity(0.2))

                statItem(
                    title: "Their Wins",
                    value: "\(tally?.winsFor(userId: friend.user.id) ?? 0)",
                    color: .red
                )

                Divider()
                    .frame(height: 40)
                    .background(.white.opacity(0.2))

                statItem(
                    title: "Total Bets",
                    value: "\(tally?.totalBets ?? 0)",
                    color: .blue
                )
            }
            .padding(.vertical, 20)
            .glassEffect(.regular.tint(friend.user.color.opacity(0.2)), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func statItem(title: String, value: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(color)

            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
    }

    private var challengeButton: some View {
        Button {
            showCreateBet = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                Text("Challenge \(friend.user.name)")
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
        }
        .glassEffect(.regular.tint(friend.user.color.opacity(0.4)).interactive(), in: .capsule)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Bet History")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            if betHistory.isEmpty {
                Text("No bets yet. Challenge them!")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 40)
            } else {
                GlassEffectContainer {
                    VStack(spacing: 0) {
                        ForEach(Array(betHistory.enumerated()), id: \.element.id) { index, bet in
                            BetHistoryItem(bet: bet, friend: friend)

                            if index < betHistory.count - 1 {
                                Divider()
                                    .background(.white.opacity(0.1))
                                    .padding(.horizontal, 16)
                            }
                        }
                    }
                    .glassEffect(.regular.tint(.purple.opacity(0.1)), in: RoundedRectangle(cornerRadius: 20))
                }
            }
        }
    }
}

// MARK: - Bet History Item
struct BetHistoryItem: View {
    @EnvironmentObject var appState: AppState
    let bet: Bet
    let friend: Friend

    var didWin: Bool? {
        guard let winnerId = bet.winnerId, let currentUser = appState.currentUser else { return nil }
        return winnerId == currentUser.id
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(bet.description)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(bet.createdAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.4))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("$\(String(format: "%.2f", bet.amount))")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)

                if let didWin = didWin {
                    Text(didWin ? "Won" : "Lost")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(didWin ? .green : .red)
                } else {
                    Text(bet.status.rawValue)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(bet.status.color)
                }
            }
        }
        .padding(16)
    }
}

#Preview {
    FriendsView()
        .environmentObject(AppState())
}
