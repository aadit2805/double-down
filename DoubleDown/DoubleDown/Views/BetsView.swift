import SwiftUI

struct BetsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedFilter: BetFilter = .active
    @State private var showCreateBet = false
    @Namespace private var filterNamespace

    enum BetFilter: String, CaseIterable {
        case active = "Active"
        case pending = "Pending"
        case completed = "History"

        var statuses: [BetStatus] {
            switch self {
            case .active: return [.active]
            case .pending: return [.pending]
            case .completed: return [.completed, .cancelled, .declined]
            }
        }
    }

    var filteredBets: [Bet] {
        appState.bets
            .filter { selectedFilter.statuses.contains($0.status) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                headerSection

                // Filter pills
                filterSection

                // Bets list
                betsListSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showCreateBet) {
            CreateBetView()
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your Bets")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("\(appState.bets.count) total bets")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            Button {
                showCreateBet = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
            }
            .glassEffect(.regular.tint(.purple.opacity(0.3)).interactive(), in: .circle)
        }
    }

    // MARK: - Filter Section
    private var filterSection: some View {
        GlassEffectContainer {
            HStack(spacing: 8) {
                ForEach(BetFilter.allCases, id: \.self) { filter in
                    filterPill(for: filter)
                }
            }
            .padding(6)
            .glassEffect(.regular.tint(.white.opacity(0.1)), in: .capsule)
        }
    }

    private func filterPill(for filter: BetFilter) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) {
                selectedFilter = filter
            }
        } label: {
            Text(filter.rawValue)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(selectedFilter == filter ? .white : .white.opacity(0.5))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background {
                    if selectedFilter == filter {
                        Capsule()
                            .fill(.white.opacity(0.2))
                            .matchedGeometryEffect(id: "filter", in: filterNamespace)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bets List
    private var betsListSection: some View {
        VStack(spacing: 12) {
            if filteredBets.isEmpty {
                emptyStateView
            } else {
                GlassEffectContainer {
                    VStack(spacing: 0) {
                        ForEach(Array(filteredBets.enumerated()), id: \.element.id) { index, bet in
                            BetListItem(bet: bet)

                            if index < filteredBets.count - 1 {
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
            Image(systemName: selectedFilter == .active ? "flame" : "clock")
                .font(.system(size: 48))
                .foregroundStyle(.white.opacity(0.3))

            Text("No \(selectedFilter.rawValue.lowercased()) bets")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))

            if selectedFilter == .active {
                Button {
                    showCreateBet = true
                } label: {
                    Text("Create a bet")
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

// MARK: - Bet List Item
struct BetListItem: View {
    @EnvironmentObject var appState: AppState
    let bet: Bet
    @State private var showActions = false

    var opponent: User? {
        let opponentId = bet.creatorId == appState.currentUser?.id ? bet.opponentId : bet.creatorId
        return appState.getFriend(by: opponentId)?.user
    }

    var didWin: Bool? {
        guard let winnerId = bet.winnerId, let currentUser = appState.currentUser else { return nil }
        return winnerId == currentUser.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                if let opponent = opponent {
                    AvatarView(emoji: opponent.avatarEmoji, color: opponent.color, size: 44)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        if let opponent = opponent {
                            Text("vs \(opponent.name)")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        Spacer()

                        Text("$\(String(format: "%.2f", bet.amount))")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }

                    Text(bet.description)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.7))
                        .lineLimit(1)
                }
            }

            HStack {
                // Status badge
                HStack(spacing: 4) {
                    Image(systemName: bet.status.icon)
                        .font(.system(size: 10))
                    Text(bet.status.rawValue)
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(bet.status.color)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(bet.status.color.opacity(0.2))
                .clipShape(Capsule())

                // Win/Loss indicator for completed bets
                if let didWin = didWin {
                    HStack(spacing: 4) {
                        Image(systemName: didWin ? "trophy.fill" : "xmark")
                            .font(.system(size: 10))
                        Text(didWin ? "Won" : "Lost")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(didWin ? .green : .red)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background((didWin ? Color.green : Color.red).opacity(0.2))
                    .clipShape(Capsule())
                }

                Spacer()

                // Time ago
                Text(timeAgo(from: bet.createdAt))
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.4))
            }

            // Action buttons for active bets
            if bet.status == .active {
                HStack(spacing: 8) {
                    Button {
                        if let currentUser = appState.currentUser {
                            withAnimation {
                                appState.resolveBet(bet, winnerId: currentUser.id)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "trophy.fill")
                            Text("I Won")
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.green.opacity(0.8))
                        .clipShape(Capsule())
                    }

                    Button {
                        if let opponent = opponent {
                            withAnimation {
                                appState.resolveBet(bet, winnerId: opponent.id)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "hand.thumbsdown.fill")
                            Text("I Lost")
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.red.opacity(0.8))
                        .clipShape(Capsule())
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(16)
    }

    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    BetsView()
        .environmentObject(AppState())
}
