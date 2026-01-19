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
        List {
            if filteredFriends.isEmpty {
                emptyStateView
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            } else {
                ForEach(filteredFriends) { friend in
                    FriendRow(friend: friend)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: Spacing.xs, leading: 0, bottom: Spacing.xs, trailing: 0))
                }
            }
        }
        .listStyle(.plain)
        .searchable(text: $searchText, prompt: "Search friends")
        .background(Color.appBackground)
        .navigationTitle("Friends")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Haptics.light()
                    showAddFriend = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                }
            }
        }
        .sheet(isPresented: $showAddFriend) {
            AddFriendView()
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "person.2")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Color.textTertiary)

            Text(searchText.isEmpty ? "No friends yet" : "No matches")
                .font(.headline)
                .foregroundStyle(Color.textSecondary)

            if searchText.isEmpty {
                Button {
                    showAddFriend = true
                } label: {
                    Text("Add a friend")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .padding(.top, Spacing.xs)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
        .padding(.horizontal, Spacing.lg)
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
            Haptics.light()
            showBetSheet = true
        } label: {
            HStack(spacing: Spacing.md) {
                AvatarView(name: friend.user.name, color: friend.user.color, size: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(friend.user.name)
                        .font(.headline)
                        .foregroundStyle(Color.textPrimary)

                    Text("@\(friend.user.username)")
                        .font(.caption)
                        .foregroundStyle(Color.textTertiary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(record)
                        .font(.system(.subheadline, design: .monospaced).weight(.bold))
                        .foregroundStyle(Color.textPrimary)

                    Text(formatEarnings(earnings))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(earnings >= 0 ? Color.positive : Color.negative)
                }

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.textTertiary)
            }
            .padding(Spacing.lg)
            .background(Color.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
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
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    profileHeader
                    statsSection
                    challengeButton
                    historySection
                }
                .padding(Spacing.lg)
                .padding(.bottom, Spacing.lg)
            }
            .background(Color.appBackground)
            .navigationTitle(friend.user.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showCreateBet) {
            CreateBetView(preselectedFriend: friend)
        }
    }

    private var profileHeader: some View {
        VStack(spacing: Spacing.md) {
            AvatarView(name: friend.user.name, color: friend.user.color, size: 80)

            VStack(spacing: Spacing.xs) {
                Text(friend.user.name)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.textPrimary)

                Text("@\(friend.user.username)")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
            }
        }
    }

    private var statsSection: some View {
        HStack(spacing: Spacing.md) {
            statItem(
                value: "\(tally?.winsFor(userId: appState.currentUser?.id ?? UUID()) ?? 0)",
                label: "Your Wins",
                color: .positive
            )

            statItem(
                value: "\(tally?.winsFor(userId: friend.user.id) ?? 0)",
                label: "Their Wins",
                color: .negative
            )

            statItem(
                value: "\(tally?.totalBets ?? 0)",
                label: "Total",
                color: .brand
            )
        }
    }

    private func statItem(value: String, label: String, color: Color) -> some View {
        VStack(spacing: Spacing.xs) {
            Text(value)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(color)

            Text(label)
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.lg)
        .cardStyle()
    }

    private var challengeButton: some View {
        Button {
            Haptics.medium()
            showCreateBet = true
        } label: {
            Text("Challenge \(friend.user.name)")
        }
        .buttonStyle(.primary)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("History")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.textPrimary)

            if betHistory.isEmpty {
                Text("No bets yet")
                    .font(.subheadline)
                    .foregroundStyle(Color.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, Spacing.xxl)
                    .cardStyle()
            } else {
                LazyVStack(spacing: Spacing.sm) {
                    ForEach(betHistory) { bet in
                        BetHistoryItem(bet: bet, friend: friend)
                    }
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
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(bet.description)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.textPrimary)
                    .lineLimit(1)

                Text(bet.createdAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(Color.textTertiary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: Spacing.xs) {
                Text("$\(String(format: "%.2f", bet.amount))")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(Color.brand)

                if let didWin = didWin {
                    Text(didWin ? "Won" : "Lost")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(didWin ? Color.positive : Color.negative)
                } else {
                    Text(bet.status.rawValue)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(bet.status.color)
                }
            }
        }
        .cardStyle()
    }
}

#Preview {
    NavigationStack {
        FriendsView()
            .environmentObject(AppState())
    }
}
