import SwiftUI

struct CreateBetView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    var preselectedFriend: Friend?

    @State private var selectedFriend: Friend?
    @State private var betDescription: String = ""
    @State private var amount: Double = 1.0
    @State private var showFriendPicker = false

    private let amounts: [Double] = [0.25, 0.50, 1.0, 2.0, 5.0, 10.0, 20.0]

    var canCreate: Bool {
        selectedFriend != nil && !betDescription.trimmingCharacters(in: .whitespaces).isEmpty && amount > 0
    }

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.05, blue: 0.15),
                    Color(red: 0.15, green: 0.05, blue: 0.2),
                    Color(red: 0.05, green: 0.1, blue: 0.15)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 32) {
                    // Header
                    headerSection

                    // Friend selector
                    friendSection

                    // Bet description
                    descriptionSection

                    // Amount selector
                    amountSection

                    // Quick templates
                    templatesSection

                    // Create button
                    createButton

                    Spacer(minLength: 100)
                }
                .padding(24)
            }
        }
        .onAppear {
            if let preselectedFriend = preselectedFriend {
                selectedFriend = preselectedFriend
            }
        }
    }

    // MARK: - Header
    private var headerSection: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(width: 32, height: 32)
            }
            .glassEffect(.regular.tint(.white.opacity(0.1)).interactive(), in: .circle)

            Spacer()

            Text("New Bet")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)

            Spacer()

            // Spacer for centering
            Color.clear.frame(width: 32, height: 32)
        }
    }

    // MARK: - Friend Section
    private var friendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Challenge")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))

            Button {
                showFriendPicker = true
            } label: {
                HStack(spacing: 12) {
                    if let friend = selectedFriend {
                        AvatarView(emoji: friend.user.avatarEmoji, color: friend.user.color, size: 44)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(friend.user.name)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white)

                            Text("@\(friend.user.username)")
                                .font(.system(size: 13))
                                .foregroundStyle(.white.opacity(0.5))
                        }
                    } else {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 24))
                            .foregroundStyle(.white.opacity(0.5))
                            .frame(width: 44, height: 44)
                            .background(.white.opacity(0.1))
                            .clipShape(Circle())

                        Text("Select a friend")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white.opacity(0.5))
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.3))
                }
                .padding(16)
            }
            .glassEffect(.regular.tint(.purple.opacity(0.15)).interactive(), in: RoundedRectangle(cornerRadius: 16))
        }
        .sheet(isPresented: $showFriendPicker) {
            FriendPickerView(selectedFriend: $selectedFriend)
        }
    }

    // MARK: - Description Section
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("The Bet")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))

            TextField("What's the wager?", text: $betDescription, axis: .vertical)
                .font(.system(size: 16))
                .foregroundStyle(.white)
                .lineLimit(3...6)
                .padding(16)
                .tint(.purple)
                .glassEffect(.regular.tint(.purple.opacity(0.15)), in: RoundedRectangle(cornerRadius: 16))
        }
    }

    // MARK: - Amount Section
    private var amountSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Amount")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.6))

                Spacer()

                Text("$\(String(format: "%.2f", amount))")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            GlassEffectContainer {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(amounts, id: \.self) { value in
                            amountPill(value)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.vertical, 4)
                }
            }
        }
    }

    private func amountPill(_ value: Double) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) {
                amount = value
            }
        } label: {
            Text("$\(String(format: value == floor(value) ? "%.0f" : "%.2f", value))")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(amount == value ? .white : .white.opacity(0.6))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .glassEffect(
            amount == value
                ? .regular.tint(.purple.opacity(0.4)).interactive()
                : .regular.tint(.white.opacity(0.1)).interactive(),
            in: .capsule
        )
    }

    // MARK: - Templates Section
    private var templatesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quick Ideas")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.6))

            GlassEffectContainer {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 10) {
                    ForEach(BetTemplate.templates.prefix(6)) { template in
                        templateButton(template)
                    }
                }
            }
        }
    }

    private func templateButton(_ template: BetTemplate) -> some View {
        Button {
            betDescription = template.title
            amount = template.suggestedAmount
        } label: {
            VStack(spacing: 6) {
                Text(template.emoji)
                    .font(.system(size: 24))

                Text(template.title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(.purple.opacity(0.1)).interactive(), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Create Button
    private var createButton: some View {
        Button {
            createBet()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                Text("Double Down")
            }
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
        }
        .disabled(!canCreate)
        .opacity(canCreate ? 1 : 0.5)
        .glassEffect(.regular.tint(.purple.opacity(0.4)).interactive(), in: .capsule)
    }

    private func createBet() {
        guard let friend = selectedFriend else { return }

        appState.createBet(
            opponentId: friend.user.id,
            description: betDescription,
            amount: amount
        )

        dismiss()
    }
}

// MARK: - Friend Picker
struct FriendPickerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @Binding var selectedFriend: Friend?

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

            VStack(spacing: 24) {
                // Header
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white.opacity(0.6))
                            .frame(width: 32, height: 32)
                    }
                    .glassEffect(.regular.tint(.white.opacity(0.1)).interactive(), in: .circle)

                    Spacer()

                    Text("Select Friend")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)

                    Spacer()

                    Color.clear.frame(width: 32, height: 32)
                }

                // Friends list
                ScrollView {
                    GlassEffectContainer {
                        VStack(spacing: 0) {
                            ForEach(Array(appState.friends.enumerated()), id: \.element.id) { index, friend in
                                Button {
                                    selectedFriend = friend
                                    dismiss()
                                } label: {
                                    HStack(spacing: 12) {
                                        AvatarView(emoji: friend.user.avatarEmoji, color: friend.user.color, size: 44)

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(friend.user.name)
                                                .font(.system(size: 16, weight: .semibold))
                                                .foregroundStyle(.white)

                                            Text("@\(friend.user.username)")
                                                .font(.system(size: 13))
                                                .foregroundStyle(.white.opacity(0.5))
                                        }

                                        Spacer()

                                        if selectedFriend?.id == friend.id {
                                            Image(systemName: "checkmark.circle.fill")
                                                .font(.system(size: 20))
                                                .foregroundStyle(.purple)
                                        }
                                    }
                                    .padding(16)
                                }
                                .buttonStyle(.plain)

                                if index < appState.friends.count - 1 {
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
            .padding(24)
        }
    }
}

#Preview {
    CreateBetView()
        .environmentObject(AppState())
}
