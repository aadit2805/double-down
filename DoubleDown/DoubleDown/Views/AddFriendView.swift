import SwiftUI

struct AddFriendView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var name: String = ""
    @State private var username: String = ""
    @State private var selectedEmoji: String = "🔥"
    @State private var selectedColor: String = "orange"

    var canAdd: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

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
                            Image(systemName: "xmark")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white.opacity(0.6))
                                .frame(width: 32, height: 32)
                        }
                        .glassEffect(.regular.tint(.white.opacity(0.1)).interactive(), in: .circle)

                        Spacer()

                        Text("Add Friend")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)

                        Spacer()

                        Color.clear.frame(width: 32, height: 32)
                    }

                    // Avatar preview
                    VStack(spacing: 16) {
                        AvatarView(emoji: selectedEmoji, color: colorFromString(selectedColor), size: 100)

                        if !name.isEmpty {
                            Text(name)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }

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
                        Text("Friend's Name")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.6))

                        TextField("Enter name", text: $name)
                            .font(.system(size: 16))
                            .foregroundStyle(.white)
                            .padding(16)
                            .tint(.purple)
                            .glassEffect(.regular.tint(.white.opacity(0.1)), in: RoundedRectangle(cornerRadius: 12))
                    }

                    // Username field
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Username (optional)")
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

                    // Add button
                    Button {
                        addFriend()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "person.badge.plus")
                            Text("Add Friend")
                        }
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                    }
                    .disabled(!canAdd)
                    .opacity(canAdd ? 1 : 0.5)
                    .glassEffect(.regular.tint(.purple.opacity(0.4)).interactive(), in: .capsule)

                    Spacer(minLength: 50)
                }
                .padding(24)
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

    private func addFriend() {
        let cleanUsername = username.isEmpty ? name.lowercased().replacingOccurrences(of: " ", with: "_") : username

        let user = User(
            name: name,
            username: cleanUsername,
            avatarEmoji: selectedEmoji,
            avatarColor: selectedColor
        )

        appState.addFriend(user)
        dismiss()
    }
}

#Preview {
    AddFriendView()
        .environmentObject(AppState())
}
