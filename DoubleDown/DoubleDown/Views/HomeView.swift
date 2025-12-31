import SwiftUI

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var showCreateBet = false
    @Namespace private var homeNamespace

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                headerSection

                // Stats cards
                statsSection

                // Active bets
                activeBetsSection

                // Quick actions
                quickActionsSection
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
                Text("Double Down")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("Make it interesting")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }

            Spacer()

            if let user = appState.currentUser {
                AvatarView(emoji: user.avatarEmoji, color: user.color, size: 50)
            }
        }
    }

    // MARK: - Stats Section
    private var statsSection: some View {
        GlassEffectContainer {
            HStack(spacing: 16) {
                StatCard(
                    title: "Wins",
                    value: "\(appState.totalWins())",
                    icon: "trophy.fill",
                    color: .green
                )
                .glassEffect(.regular.tint(.green.opacity(0.2)), in: RoundedRectangle(cornerRadius: 20))

                StatCard(
                    title: "Losses",
                    value: "\(appState.totalLosses())",
                    icon: "xmark.circle.fill",
                    color: .red
                )
                .glassEffect(.regular.tint(.red.opacity(0.2)), in: RoundedRectangle(cornerRadius: 20))

                StatCard(
                    title: "Balance",
                    value: formatCurrency(appState.totalEarnings()),
                    icon: "dollarsign.circle.fill",
                    color: appState.totalEarnings() >= 0 ? .green : .red
                )
                .glassEffect(.regular.tint((appState.totalEarnings() >= 0 ? Color.green : Color.red).opacity(0.2)), in: RoundedRectangle(cornerRadius: 20))
            }
        }
    }

    // MARK: - Active Bets Section
    private var activeBetsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Active Bets")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Spacer()

                Text("\(appState.getActiveBets().count)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background {
                        Capsule()
                            .fill(.white.opacity(0.2))
                    }
            }

            if appState.getActiveBets().isEmpty {
                emptyBetsView
            } else {
                GlassEffectContainer {
                    VStack(spacing: 12) {
                        ForEach(appState.getActiveBets().prefix(3)) { bet in
                            BetCard(bet: bet)
                                .glassEffect(.regular.tint(.purple.opacity(0.15)), in: RoundedRectangle(cornerRadius: 16))
                        }
                    }
                }
            }
        }
    }

    private var emptyBetsView: some View {
        VStack(spacing: 16) {
            Image(systemName: "dice.fill")
                .font(.system(size: 48))
                .foregroundStyle(.white.opacity(0.3))

            Text("No active bets")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))

            Text("Challenge a friend!")
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.3))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .glassEffect(.regular.tint(.white.opacity(0.05)), in: RoundedRectangle(cornerRadius: 24))
    }

    // MARK: - Quick Actions
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Quick Bet")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            GlassEffectContainer {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 12) {
                    ForEach(BetTemplate.templates.prefix(4)) { template in
                        QuickBetButton(template: template) {
                            showCreateBet = true
                        }
                        .glassEffect(.regular.tint(.purple.opacity(0.1)).interactive(), in: RoundedRectangle(cornerRadius: 16))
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

// MARK: - Stat Card
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }
}

// MARK: - Quick Bet Button
struct QuickBetButton: View {
    let template: BetTemplate
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(template.emoji)
                    .font(.system(size: 32))

                Text(template.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)

                Text("$\(String(format: "%.0f", template.suggestedAmount))")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Bet Card
struct BetCard: View {
    @EnvironmentObject var appState: AppState
    let bet: Bet
    @State private var showResolve = false

    var opponent: User? {
        let opponentId = bet.creatorId == appState.currentUser?.id ? bet.opponentId : bet.creatorId
        return appState.getFriend(by: opponentId)?.user
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                if let opponent = opponent {
                    AvatarView(emoji: opponent.avatarEmoji, color: opponent.color, size: 36)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("vs \(opponent.name)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)

                        Text(bet.status.rawValue)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(bet.status.color)
                    }
                }

                Spacer()

                Text("$\(String(format: "%.2f", bet.amount))")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            Text(bet.description)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.8))
                .lineLimit(2)

            if bet.status == .active {
                HStack(spacing: 8) {
                    Button {
                        if let currentUser = appState.currentUser {
                            appState.resolveBet(bet, winnerId: currentUser.id)
                        }
                    } label: {
                        Text("I Won")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.green.opacity(0.8))
                            .clipShape(Capsule())
                    }

                    Button {
                        if let opponent = opponent {
                            appState.resolveBet(bet, winnerId: opponent.id)
                        }
                    } label: {
                        Text("I Lost")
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
}

#Preview {
    HomeView()
        .environmentObject(AppState())
}
