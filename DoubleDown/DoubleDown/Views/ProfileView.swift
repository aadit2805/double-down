import SwiftUI
import Clerk

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @AppStorage("doubledown_onboarding_complete") private var hasCompletedOnboarding = false
    @State private var showEditProfile = false
    @State private var showResetConfirm = false
    @State private var showSignOutConfirm = false

    var body: some View {
        List {
            // Profile section
            Section {
                profileCard
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }

            // Stats section
            Section {
                statsOverview
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }

            // Leaderboard section
            Section {
                leaderboardSection
            } header: {
                Text("Leaderboard")
            }

            // Settings section
            Section {
                Button {
                    showEditProfile = true
                } label: {
                    Label("Edit Profile", systemImage: "person.circle")
                }

                Button(role: .destructive) {
                    showResetConfirm = true
                } label: {
                    Label("Reset Data", systemImage: "arrow.counterclockwise")
                }

                Button(role: .destructive) {
                    showSignOutConfirm = true
                } label: {
                    Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                }
            } header: {
                Text("Settings")
            }
        }
        .listStyle(.insetGrouped)
        .background(Color.appBackground)
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showEditProfile) {
            EditProfileView()
        }
        .alert("Reset All Data?", isPresented: $showResetConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                Haptics.warning()
                appState.resetData()
            }
        } message: {
            Text("This will delete all your bets, friends, and history. This cannot be undone.")
        }
        .alert("Sign Out?", isPresented: $showSignOutConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Sign Out", role: .destructive) {
                Task {
                    try? await Clerk.shared.signOut()
                    hasCompletedOnboarding = false
                }
            }
        }
    }

    // MARK: - Profile Card

    private var profileCard: some View {
        VStack(spacing: Spacing.lg) {
            if let user = appState.currentUser {
                AvatarView(name: user.name, color: user.color, size: 80)

                VStack(spacing: Spacing.xs) {
                    Text(user.name)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Color.textPrimary)

                    Text("@\(user.username)")
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                }

                // Win rate
                let winRate = appState.winRate() * 100
                Text("\(String(format: "%.0f", winRate))% win rate")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Color.textTertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.xl)
        .cardStyle()
    }

    // MARK: - Stats Overview

    private var statsOverview: some View {
        HStack(spacing: Spacing.md) {
            statColumn(
                value: "\(appState.totalWins())",
                label: "Wins",
                color: .positive
            )

            statColumn(
                value: "\(appState.totalLosses())",
                label: "Losses",
                color: .negative
            )

            statColumn(
                value: formatCurrency(appState.totalEarnings()),
                label: "Net",
                color: appState.totalEarnings() >= 0 ? .positive : .negative
            )
        }
    }

    private func statColumn(value: String, label: String, color: Color) -> some View {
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

    // MARK: - Leaderboard

    @ViewBuilder
    private var leaderboardSection: some View {
        if sortedFriendsByEarnings.isEmpty {
            Text("Add friends to see your leaderboard")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
        } else {
            ForEach(Array(sortedFriendsByEarnings.prefix(5).enumerated()), id: \.element.id) { index, friend in
                leaderboardRow(friend: friend, rank: index + 1)
            }
        }
    }

    private var sortedFriendsByEarnings: [Friend] {
        appState.friends.sorted { friend1, friend2 in
            let earnings1 = appState.getTally(with: friend1.user.id)?.earningsFor(userId: appState.currentUser?.id ?? UUID()) ?? 0
            let earnings2 = appState.getTally(with: friend2.user.id)?.earningsFor(userId: appState.currentUser?.id ?? UUID()) ?? 0
            return earnings1 > earnings2
        }
    }

    private func leaderboardRow(friend: Friend, rank: Int) -> some View {
        let tally = appState.getTally(with: friend.user.id)
        let earnings = tally?.earningsFor(userId: appState.currentUser?.id ?? UUID()) ?? 0
        let wins = tally?.winsFor(userId: appState.currentUser?.id ?? UUID()) ?? 0

        return HStack(spacing: Spacing.md) {
            Text("\(rank)")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(rankColor(rank))
                .frame(width: 24)

            AvatarView(name: friend.user.name, color: friend.user.color, size: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(friend.user.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.textPrimary)

                Text("\(wins) wins")
                    .font(.caption)
                    .foregroundStyle(Color.textTertiary)
            }

            Spacer()

            Text(formatCurrency(earnings))
                .font(.subheadline.weight(.bold))
                .foregroundStyle(earnings >= 0 ? Color.positive : Color.negative)
        }
    }

    private func rankColor(_ rank: Int) -> Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .brown
        default: return Color.textTertiary
        }
    }

    private func formatCurrency(_ amount: Double) -> String {
        if amount >= 0 {
            return "+$\(String(format: "%.0f", amount))"
        } else {
            return "-$\(String(format: "%.0f", abs(amount)))"
        }
    }
}

// MARK: - Edit Profile View

struct EditProfileView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var name: String = ""
    @State private var username: String = ""
    @State private var selectedColor: AvatarColor = .blue

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        AvatarView(
                            name: name.isEmpty ? "You" : name,
                            color: selectedColor.color,
                            size: 80
                        )
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section {
                    TextField("Name", text: $name)
                        .textContentType(.name)

                    TextField("Username", text: $username)
                        .textContentType(.username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Avatar Color") {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: Spacing.md) {
                        ForEach(AvatarColor.allCases, id: \.self) { color in
                            Button {
                                Haptics.selection()
                                selectedColor = color
                            } label: {
                                ZStack {
                                    Circle()
                                        .fill(color.color)
                                        .frame(width: 44, height: 44)

                                    if selectedColor == color {
                                        Circle()
                                            .stroke(Color.textPrimary, lineWidth: 3)
                                            .frame(width: 52, height: 52)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, Spacing.sm)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveProfile()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .onAppear {
            if let user = appState.currentUser {
                name = user.name
                username = user.username
                selectedColor = AvatarColor(rawValue: user.avatarColor) ?? .blue
            }
        }
    }

    private func saveProfile() {
        appState.updateUser(
            name: name.isEmpty ? nil : name,
            username: username.isEmpty ? nil : username,
            color: selectedColor.rawValue
        )
        dismiss()
    }
}

#Preview {
    NavigationStack {
        ProfileView()
            .environmentObject(AppState())
    }
}
