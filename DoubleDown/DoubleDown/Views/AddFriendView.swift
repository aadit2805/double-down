import SwiftUI

struct AddFriendView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    @State private var name: String = ""
    @State private var username: String = ""
    @State private var selectedColor: AvatarColor = .green

    var canAdd: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                // Avatar preview
                Section {
                    HStack {
                        Spacer()
                        VStack(spacing: Spacing.md) {
                            AvatarView(
                                name: name.isEmpty ? "?" : name,
                                color: selectedColor.color,
                                size: 80
                            )

                            if !name.isEmpty {
                                Text(name)
                                    .font(.headline)
                                    .foregroundStyle(Color.textPrimary)
                            }
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                // Name and username
                Section {
                    TextField("Name", text: $name)
                        .textContentType(.name)

                    TextField("Username (optional)", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                // Color picker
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

                // Add button
                Section {
                    Button {
                        Haptics.success()
                        addFriend()
                    } label: {
                        Text("Add Friend")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canAdd)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
            }
            .navigationTitle("Add Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func addFriend() {
        let cleanUsername = username.isEmpty
            ? name.lowercased().replacingOccurrences(of: " ", with: "_")
            : username

        let user = User(
            name: name,
            username: cleanUsername,
            avatarColor: selectedColor.rawValue
        )

        appState.addFriend(user)
        dismiss()
    }
}

#Preview {
    AddFriendView()
        .environmentObject(AppState())
}
