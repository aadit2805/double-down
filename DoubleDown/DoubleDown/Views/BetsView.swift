import SwiftUI

struct BetsView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedFilter: BetFilter = .active
    @State private var showCreateBet = false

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

        var emptyIcon: String {
            switch self {
            case .active: return "list.bullet"
            case .pending: return "clock"
            case .completed: return "clock.arrow.circlepath"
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
            VStack(spacing: Spacing.lg) {
                filterSection
                betsListSection
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.md)
            .padding(.bottom, Spacing.xxl)
        }
        .scrollIndicators(.hidden)
        .background(Color.appBackground)
        .navigationTitle("Bets")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    Haptics.light()
                    showCreateBet = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .semibold))
                }
            }
        }
        .sheet(isPresented: $showCreateBet) {
            CreateBetView()
        }
    }

    // MARK: - Filter Section

    private var filterSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.sm) {
                ForEach(BetFilter.allCases, id: \.self) { filter in
                    filterPill(for: filter)
                }
            }
        }
    }

    private func filterPill(for filter: BetFilter) -> some View {
        Button {
            Haptics.selection()
            withAnimation(.easeOut(duration: 0.2)) {
                selectedFilter = filter
            }
        } label: {
            Text(filter.rawValue)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(selectedFilter == filter ? .white : Color.textSecondary)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
                .background(selectedFilter == filter ? Color.brand : Color.secondaryBackground)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bets List

    private var betsListSection: some View {
        LazyVStack(spacing: Spacing.sm) {
            if filteredBets.isEmpty {
                emptyStateView
            } else {
                ForEach(filteredBets) { bet in
                    BetListItem(bet: bet)
                }
            }
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: selectedFilter.emptyIcon)
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Color.textTertiary)

            Text("No \(selectedFilter.rawValue.lowercased()) bets")
                .font(.headline)
                .foregroundStyle(Color.textSecondary)

            if selectedFilter == .active {
                Button {
                    showCreateBet = true
                } label: {
                    Text("Create a bet")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.regular)
                .padding(.top, Spacing.xs)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
        .cardStyle()
    }
}

// MARK: - Bet List Item

struct BetListItem: View {
    @EnvironmentObject var appState: AppState
    let bet: Bet

    var opponent: User? {
        let opponentId = bet.creatorId == appState.currentUser?.id ? bet.opponentId : bet.creatorId
        return appState.getFriend(by: opponentId)?.user
    }

    var didWin: Bool? {
        guard let winnerId = bet.winnerId, let currentUser = appState.currentUser else { return nil }
        return winnerId == currentUser.id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // Header row
            HStack(spacing: Spacing.md) {
                if let opponent = opponent {
                    AvatarView(name: opponent.name, color: opponent.color, size: 44)
                }

                VStack(alignment: .leading, spacing: Spacing.xs) {
                    HStack {
                        if let opponent = opponent {
                            Text("vs \(opponent.name)")
                                .font(.headline)
                                .foregroundStyle(Color.textPrimary)
                        }

                        Spacer()

                        Text("$\(String(format: "%.2f", bet.amount))")
                            .font(.system(.body, design: .rounded).weight(.bold))
                            .foregroundStyle(Color.brand)
                    }

                    Text(bet.description)
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                        .lineLimit(1)
                }
            }

            // Status row
            HStack(spacing: Spacing.sm) {
                HStack(spacing: Spacing.xs) {
                    Circle()
                        .fill(bet.status.color)
                        .frame(width: 6, height: 6)
                    Text(bet.status.rawValue)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Color.textSecondary)
                }

                if let didWin = didWin {
                    Text(didWin ? "Won" : "Lost")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(didWin ? Color.positive : Color.negative)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, Spacing.xs)
                        .background((didWin ? Color.positive : Color.negative).opacity(0.15))
                        .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                }

                Spacer()

                Text(timeAgo(from: bet.createdAt))
                    .font(.caption)
                    .foregroundStyle(Color.textTertiary)
            }

            // Action buttons for active bets
            if bet.status == .active {
                HStack(spacing: Spacing.sm) {
                    Button {
                        Haptics.success()
                        if let currentUser = appState.currentUser {
                            withAnimation {
                                appState.resolveBet(bet, winnerId: currentUser.id)
                            }
                        }
                    } label: {
                        Text("I Won")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.md)
                            .background(Color.positive)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                    }

                    Button {
                        Haptics.error()
                        if let opponent = opponent {
                            withAnimation {
                                appState.resolveBet(bet, winnerId: opponent.id)
                            }
                        }
                    } label: {
                        Text("I Lost")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.md)
                            .background(Color.negative)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .cardStyle()
    }

    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

#Preview {
    NavigationStack {
        BetsView()
            .environmentObject(AppState())
    }
}
