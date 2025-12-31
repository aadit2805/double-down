import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var appState: AppState
    @State private var showEditProfile = false
    @State private var showResetConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                headerSection

                // Profile card
                profileCard

                // Stats overview
                statsOverview

                // Leaderboard
                leaderboardSection

                // Settings
                settingsSection
            }
            .padding(.horizontal, 20)
            .padding(.top, 60)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showEditProfile) {
            EditProfileView()
        }
        .alert("Reset All Data?", isPresented: $showResetConfirm) {
            Button("Cancel", role: .cancel) { }
            Button("Reset", role: .destructive) {
                appState.resetData()
            }
        } message: {
            Text("This will delete all your bets, friends, and history. This cannot be undone.")
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            Text("Profile")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Spacer()

            Button {
                showEditProfile = true
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
            }
            .glassEffect(.regular.tint(.purple.opacity(0.3)).interactive(), in: .circle)
        }
    }

    // MARK: - Profile Card
    private var profileCard: some View {
        GlassEffectContainer {
            VStack(spacing: 20) {
                if let user = appState.currentUser {
                    AvatarView(emoji: user.avatarEmoji, color: user.color, size: 100)

                    VStack(spacing: 4) {
                        Text(user.name)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text("@\(user.username)")
                            .font(.system(size: 16))
                            .foregroundStyle(.white.opacity(0.5))
                    }

                    // Win rate
                    let totalGames = appState.totalWins() + appState.totalLosses()
                    let winRate = totalGames > 0 ? Double(appState.totalWins()) / Double(totalGames) * 100 : 0

                    HStack(spacing: 8) {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.system(size: 14))
                        Text("\(String(format: "%.0f", winRate))% win rate")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.6))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
            .glassEffect(.regular.tint(.purple.opacity(0.2)), in: RoundedRectangle(cornerRadius: 28))
        }
    }

    // MARK: - Stats Overview
    private var statsOverview: some View {
        GlassEffectContainer {
            HStack(spacing: 0) {
                statColumn(
                    value: "\(appState.totalWins())",
                    label: "Total Wins",
                    icon: "trophy.fill",
                    color: .green
                )

                Divider()
                    .frame(height: 50)
                    .background(.white.opacity(0.2))

                statColumn(
                    value: "\(appState.totalLosses())",
                    label: "Total Losses",
                    icon: "xmark.circle.fill",
                    color: .red
                )

                Divider()
                    .frame(height: 50)
                    .background(.white.opacity(0.2))

                statColumn(
                    value: formatCurrency(appState.totalEarnings()),
                    label: "Net Balance",
                    icon: "dollarsign.circle.fill",
                    color: appState.totalEarnings() >= 0 ? .green : .red
                )
            }
            .padding(.vertical, 24)
            .glassEffect(.regular.tint(.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private func statColumn(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Leaderboard
    private var leaderboardSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Leaderboard")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            GlassEffectContainer {
                VStack(spacing: 0) {
                    ForEach(Array(sortedFriendsByEarnings.enumerated()), id: \.element.id) { index, friend in
                        leaderboardRow(friend: friend, rank: index + 1)

                        if index < sortedFriendsByEarnings.count - 1 {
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

        return HStack(spacing: 14) {
            // Rank badge
            Text("\(rank)")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background {
                    Circle()
                        .fill(rankColor(rank).opacity(0.3))
                }

            AvatarView(emoji: friend.user.avatarEmoji, color: friend.user.color, size: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text(friend.user.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)

                Text("\(wins) wins")
                    .font(.system(size: 12))
                    .foregroundStyle(.white.opacity(0.5))
            }

            Spacer()

            Text(formatCurrency(earnings))
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(earnings >= 0 ? .green : .red)
        }
        .padding(16)
    }

    private func rankColor(_ rank: Int) -> Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange
        default: return .white.opacity(0.3)
        }
    }

    // MARK: - Settings
    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Settings")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            GlassEffectContainer {
                VStack(spacing: 0) {
                    settingsRow(icon: "arrow.triangle.2.circlepath", title: "Reset Data", color: .red) {
                        showResetConfirm = true
                    }
                }
                .glassEffect(.regular.tint(.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 20))
            }
        }
    }

    private func settingsRow(icon: String, title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundStyle(color)
                    .frame(width: 32)

                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.3))
            }
            .padding(16)
        }
        .buttonStyle(.plain)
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
    @State private var selectedEmoji: String = "😎"
    @State private var selectedColor: String = "purple"

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    Color(red: 0.1, green: 0.05, blue: 0.2),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    // Header
                    HStack {
                        Button {
                            dismiss()
                        } label: {
                            Text("Cancel")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(.white.opacity(0.6))
                        }

                        Spacer()

                        Text("Edit Profile")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)

                        Spacer()

                        Button {
                            saveProfile()
                        } label: {
                            Text("Save")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.purple)
                        }
                    }

                    // Avatar preview
                    AvatarView(emoji: selectedEmoji, color: colorFromString(selectedColor), size: 100)

                    // Emoji picker
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Choose Avatar")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))

                        GlassEffectContainer {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                                ForEach(User.avatarEmojis, id: \.self) { emoji in
                                    Button {
                                        selectedEmoji = emoji
                                    } label: {
                                        Text(emoji)
                                            .font(.system(size: 28))
                                            .frame(width: 44, height: 44)
                                            .background(selectedEmoji == emoji ? .white.opacity(0.2) : .clear)
                                            .clipShape(Circle())
                                    }
                                }
                            }
                            .padding(16)
                        }
                    }

                    // Color picker
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Choose Color")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))

                        GlassEffectContainer {
                            HStack(spacing: 12) {
                                ForEach(User.avatarColors, id: \.self) { color in
                                    Button {
                                        selectedColor = color
                                    } label: {
                                        Circle()
                                            .fill(colorFromString(color))
                                            .frame(width: 36, height: 36)
                                            .overlay {
                                                if selectedColor == color {
                                                    Circle()
                                                        .stroke(.white, lineWidth: 3)
                                                }
                                            }
                                    }
                                }
                            }
                            .padding(16)
                        }
                    }

                    // Name field
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Name")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))

                        TextField("Your name", text: $name)
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .padding(16)
                            .tint(.purple)
                            .glassEffect(.regular.tint(.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 12))
                    }

                    // Username field
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Username")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))

                        TextField("@username", text: $username)
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .padding(16)
                            .tint(.purple)
                            .textInputAutocapitalization(.never)
                            .glassEffect(.regular.tint(.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 12))
                    }
                }
                .padding(24)
            }
        }
        .onAppear {
            if let user = appState.currentUser {
                name = user.name
                username = user.username
                selectedEmoji = user.avatarEmoji
                selectedColor = user.avatarColor
            }
        }
    }

    private func colorFromString(_ color: String) -> Color {
        switch color {
        case "purple": return .purple
        case "blue": return .blue
        case "green": return .green
        case "orange": return .orange
        case "pink": return .pink
        case "red": return .red
        case "yellow": return .yellow
        case "teal": return .teal
        default: return .purple
        }
    }

    private func saveProfile() {
        appState.updateUser(
            name: name.isEmpty ? nil : name,
            username: username.isEmpty ? nil : username,
            emoji: selectedEmoji,
            color: selectedColor
        )
        dismiss()
    }
}

#Preview {
    ProfileView()
        .environmentObject(AppState())
}
