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
        NavigationStack {
            Form {
                // Friend section
                Section {
                    Button {
                        showFriendPicker = true
                    } label: {
                        HStack(spacing: Spacing.md) {
                            if let friend = selectedFriend {
                                AvatarView(name: friend.user.name, color: friend.user.color, size: 40)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(friend.user.name)
                                        .font(.headline)
                                        .foregroundStyle(Color.textPrimary)

                                    Text("@\(friend.user.username)")
                                        .font(.caption)
                                        .foregroundStyle(Color.textTertiary)
                                }
                            } else {
                                Image(systemName: "person.badge.plus")
                                    .font(.title3)
                                    .foregroundStyle(Color.textTertiary)
                                    .frame(width: 40, height: 40)
                                    .background(Color.tertiaryBackground)
                                    .clipShape(Circle())

                                Text("Select a friend")
                                    .font(.subheadline)
                                    .foregroundStyle(Color.textSecondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Color.textTertiary)
                        }
                    }
                } header: {
                    Text("Challenge")
                }

                // Description section
                Section {
                    TextField("What's the wager?", text: $betDescription, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("The Bet")
                }

                // Amount section
                Section {
                    HStack {
                        Text("Amount")
                            .foregroundStyle(Color.textSecondary)
                        Spacer()
                        Text("$\(String(format: "%.2f", amount))")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                            .foregroundStyle(Color.brand)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: Spacing.sm) {
                            ForEach(amounts, id: \.self) { value in
                                amountPill(value)
                            }
                        }
                        .padding(.vertical, Spacing.xs)
                    }
                }

                // Templates section
                Section {
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: Spacing.sm) {
                        ForEach(BetTemplate.templates.prefix(6)) { template in
                            templateButton(template)
                        }
                    }
                    .padding(.vertical, Spacing.xs)
                } header: {
                    Text("Quick Ideas")
                }

                // Create button
                Section {
                    Button {
                        Haptics.success()
                        createBet()
                    } label: {
                        Text("Create Bet")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canCreate)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
            }
            .navigationTitle("New Bet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
        .sheet(isPresented: $showFriendPicker) {
            FriendPickerView(selectedFriend: $selectedFriend)
        }
        .onAppear {
            if let preselectedFriend = preselectedFriend {
                selectedFriend = preselectedFriend
            }
        }
    }

    private func amountPill(_ value: Double) -> some View {
        Button {
            Haptics.selection()
            withAnimation(.easeOut(duration: 0.15)) {
                amount = value
            }
        } label: {
            Text("$\(String(format: value == floor(value) ? "%.0f" : "%.2f", value))")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(amount == value ? .white : Color.textSecondary)
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.sm)
                .background(amount == value ? Color.brand : Color.secondaryBackground)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    private func templateButton(_ template: BetTemplate) -> some View {
        Button {
            Haptics.light()
            betDescription = template.title
            amount = template.suggestedAmount
        } label: {
            VStack(spacing: Spacing.xs) {
                Image(systemName: template.icon)
                    .font(.title3)
                    .foregroundStyle(Color.brand)

                Text(template.title)
                    .font(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.md)
            .background(Color.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
        }
        .buttonStyle(.plain)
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
        NavigationStack {
            List {
                ForEach(appState.friends) { friend in
                    Button {
                        Haptics.selection()
                        selectedFriend = friend
                        dismiss()
                    } label: {
                        HStack(spacing: Spacing.md) {
                            AvatarView(name: friend.user.name, color: friend.user.color, size: 40)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(friend.user.name)
                                    .font(.headline)
                                    .foregroundStyle(Color.textPrimary)

                                Text("@\(friend.user.username)")
                                    .font(.caption)
                                    .foregroundStyle(Color.textTertiary)
                            }

                            Spacer()

                            if selectedFriend?.id == friend.id {
                                Image(systemName: "checkmark")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Color.brand)
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Select Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    CreateBetView()
        .environmentObject(AppState())
}
