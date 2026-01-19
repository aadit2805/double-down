import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var showCreateBet = false

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.xl) {
                balanceSection
                statsSection
                activeBetsSection
                quickActionsSection
            }
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.md)
            .padding(.bottom, Spacing.xxl)
        }
        .scrollIndicators(.hidden)
        .background(Color.appBackground)
        .navigationTitle("Double Down")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if let user = appState.currentUser {
                    AvatarView(name: user.name, color: user.color, size: 32)
                }
            }
        }
        .sheet(isPresented: $showCreateBet) {
            CreateBetView()
        }
    }

    // MARK: - Balance Section

    private var balanceSection: some View {
        VStack(spacing: Spacing.sm) {
            Text("Net Balance")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)

            Text(formatCurrency(appState.totalEarnings()))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(appState.totalEarnings() >= 0 ? Color.positive : Color.negative)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
        .cardStyle()
    }

    // MARK: - Stats Section

    private var statsSection: some View {
        HStack(spacing: Spacing.md) {
            StatBox(value: "\(appState.totalWins())", label: "Wins", color: .positive)
            StatBox(value: "\(appState.totalLosses())", label: "Losses", color: .negative)
            StatBox(value: "\(appState.totalBetsCount())", label: "Total", color: .brand)
        }
    }

    // MARK: - Active Bets Section

    private var activeBetsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            HStack {
                Text("Active Bets")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)

                Spacer()

                if !appState.getActiveBets().isEmpty {
                    Text("\(appState.getActiveBets().count)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.textSecondary)
                        .padding(.horizontal, Spacing.sm)
                        .padding(.vertical, Spacing.xs)
                        .background(Color.secondaryBackground)
                        .clipShape(Capsule())
                }
            }

            if appState.getActiveBets().isEmpty {
                emptyBetsView
            } else {
                LazyVStack(spacing: Spacing.sm) {
                    ForEach(appState.getActiveBets().prefix(3)) { bet in
                        BetCard(bet: bet)
                    }
                }
            }
        }
    }

    private var emptyBetsView: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "plus.circle")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Color.textTertiary)

            Text("No active bets")
                .font(.headline)
                .foregroundStyle(Color.textSecondary)

            Text("Create one to get started")
                .font(.subheadline)
                .foregroundStyle(Color.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xxl)
        .cardStyle()
    }

    // MARK: - Quick Actions

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("Quick Bet")
                .font(.title2.weight(.semibold))
                .foregroundStyle(Color.textPrimary)

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: Spacing.sm),
                GridItem(.flexible(), spacing: Spacing.sm)
            ], spacing: Spacing.sm) {
                ForEach(BetTemplate.templates.prefix(4)) { template in
                    QuickBetButton(template: template) {
                        Haptics.light()
                        showCreateBet = true
                    }
                }
            }
        }
    }

    private func formatCurrency(_ amount: Double) -> String {
        let prefix = amount >= 0 ? "+$" : "-$"
        return "\(prefix)\(String(format: "%.0f", abs(amount)))"
    }
}

// MARK: - Stat Box

struct StatBox: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: Spacing.xs) {
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(color)

            Text(label)
                .font(.caption)
                .foregroundStyle(Color.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.lg)
        .cardStyle()
    }
}

// MARK: - Quick Bet Button

struct QuickBetButton: View {
    let template: BetTemplate
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                Image(systemName: template.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Color.brand)
                    .frame(width: 40, height: 40)
                    .background(Color.brand.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: Radius.sm))

                VStack(alignment: .leading, spacing: 2) {
                    Text(template.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.textPrimary)

                    Text("$\(String(format: "%.0f", template.suggestedAmount))")
                        .font(.caption)
                        .foregroundStyle(Color.textSecondary)
                }

                Spacer()
            }
            .cardStyle()
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Bet Card

struct BetCard: View {
    @EnvironmentObject var appState: AppState
    let bet: Bet

    var opponent: User? {
        let opponentId = bet.creatorId == appState.currentUser?.id ? bet.opponentId : bet.creatorId
        return appState.getFriend(by: opponentId)?.user
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            // Header
            HStack(spacing: Spacing.md) {
                if let opponent = opponent {
                    AvatarView(name: opponent.name, color: opponent.color, size: 44)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("vs \(opponent.name)")
                            .font(.headline)
                            .foregroundStyle(Color.textPrimary)

                        HStack(spacing: Spacing.xs) {
                            Circle()
                                .fill(bet.status.color)
                                .frame(width: 6, height: 6)
                            Text(bet.status.rawValue)
                                .font(.caption)
                                .foregroundStyle(Color.textSecondary)
                        }
                    }
                }

                Spacer()

                Text("$\(String(format: "%.2f", bet.amount))")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .foregroundStyle(Color.brand)
            }

            // Description
            Text(bet.description)
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(2)

            // Action buttons for active bets
            if bet.status == .active {
                HStack(spacing: Spacing.sm) {
                    Button {
                        Haptics.success()
                        if let currentUser = appState.currentUser {
                            appState.resolveBet(bet, winnerId: currentUser.id)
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
                            appState.resolveBet(bet, winnerId: opponent.id)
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
}

#Preview {
    NavigationStack {
        HomeView()
            .environmentObject(AppState())
    }
}
