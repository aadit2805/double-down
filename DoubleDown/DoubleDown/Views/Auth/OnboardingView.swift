import SwiftUI
import Clerk

struct OnboardingView: View {
    @EnvironmentObject var appState: AppState
    var onComplete: () -> Void = {}

    @State private var displayName = ""
    @State private var username = ""
    @State private var selectedColor: AvatarColor = .blue
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var isUsernameAvailable = true
    @State private var isCheckingUsername = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.xxl) {
                    // Header
                    header

                    // Avatar Preview
                    avatarPreview

                    // Form
                    VStack(spacing: Spacing.lg) {
                        // Display Name
                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text("Display Name")
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)

                            TextField("Your name", text: $displayName)
                                .textContentType(.name)
                                .textFieldStyle(.plain)
                                .padding(Spacing.md)
                                .background(Color.secondaryBackground)
                                .clipShape(RoundedRectangle(cornerRadius: Radius.sm))
                        }

                        // Username
                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text("Username")
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)

                            HStack {
                                Text("@")
                                    .foregroundStyle(Color.textTertiary)

                                TextField("username", text: $username)
                                    .textContentType(.username)
                                    .autocapitalization(.none)
                                    .textFieldStyle(.plain)
                                    .onChange(of: username) { _, newValue in
                                        username = newValue.lowercased().filter { $0.isLetter || $0.isNumber || $0 == "_" }
                                        checkUsernameAvailability()
                                    }

                                if isCheckingUsername {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                } else if !username.isEmpty {
                                    Image(systemName: isUsernameAvailable ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundStyle(isUsernameAvailable ? Color.positive : Color.negative)
                                }
                            }
                            .padding(Spacing.md)
                            .background(Color.secondaryBackground)
                            .clipShape(RoundedRectangle(cornerRadius: Radius.sm))

                            if !username.isEmpty && !isUsernameAvailable {
                                Text("Username is already taken")
                                    .font(.caption)
                                    .foregroundStyle(Color.negative)
                            }
                        }

                        // Color Picker
                        VStack(alignment: .leading, spacing: Spacing.sm) {
                            Text("Avatar Color")
                                .font(.subheadline)
                                .foregroundStyle(Color.textSecondary)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: Spacing.md) {
                                    ForEach(AvatarColor.allCases, id: \.self) { color in
                                        colorButton(for: color)
                                    }
                                }
                                .padding(.horizontal, Spacing.xs)
                            }
                        }

                        // Error message
                        if let error = errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(Color.negative)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .padding(.horizontal, Spacing.lg)

                    Spacer(minLength: Spacing.xxl)

                    // Continue Button
                    Button {
                        Task {
                            await createProfile()
                        }
                    } label: {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Get Started")
                        }
                    }
                    .buttonStyle(.primary)
                    .disabled(isLoading || !isFormValid)
                    .padding(.horizontal, Spacing.lg)
                }
                .padding(.top, Spacing.xl)
            }
            .background(Color.appBackground)
            .navigationBarHidden(true)
            .onAppear {
                prefillFromClerk()
            }
        }
    }

    // MARK: - Prefill from Clerk

    private func prefillFromClerk() {
        guard let user = Clerk.shared.user else { return }

        // Pre-fill display name from Clerk
        if displayName.isEmpty {
            if let firstName = user.firstName {
                if let lastName = user.lastName {
                    displayName = "\(firstName) \(lastName)"
                } else {
                    displayName = firstName
                }
            }
        }

        // Pre-fill username from Clerk or derive from email
        if username.isEmpty {
            if let clerkUsername = user.username {
                username = clerkUsername
            } else if let email = user.primaryEmailAddress?.emailAddress {
                // Derive username from email
                let emailPrefix = email.components(separatedBy: "@").first ?? ""
                username = emailPrefix.lowercased().filter { $0.isLetter || $0.isNumber || $0 == "_" }
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: Spacing.sm) {
            Text("Set Up Your Profile")
                .font(.title.weight(.bold))
                .foregroundStyle(Color.textPrimary)

            Text("Choose a username and color")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
        }
    }

    // MARK: - Avatar Preview

    private var avatarPreview: some View {
        VStack(spacing: Spacing.md) {
            ZStack {
                Circle()
                    .fill(selectedColor.color.opacity(0.15))
                    .frame(width: 100, height: 100)

                Circle()
                    .stroke(selectedColor.color.opacity(0.3), lineWidth: 2)
                    .frame(width: 100, height: 100)

                Text(initials)
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(selectedColor.color)
            }

            Text("@\(username.isEmpty ? "username" : username)")
                .font(.headline)
                .foregroundStyle(username.isEmpty ? Color.textTertiary : Color.textPrimary)
        }
    }

    // MARK: - Color Button

    private func colorButton(for color: AvatarColor) -> some View {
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
                        .frame(width: 50, height: 50)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Computed Properties

    private var initials: String {
        let name = displayName.isEmpty ? username : displayName
        let words = name.split(separator: " ")

        if words.count >= 2 {
            let first = words[0].prefix(1).uppercased()
            let last = words[1].prefix(1).uppercased()
            return first + last
        } else if let first = words.first, first.count >= 2 {
            return String(first.prefix(2)).uppercased()
        } else if let first = words.first {
            return String(first.prefix(1)).uppercased()
        }

        return "?"
    }

    private var isFormValid: Bool {
        !displayName.isEmpty &&
        !username.isEmpty &&
        username.count >= 3 &&
        isUsernameAvailable
    }

    // MARK: - Actions

    private func checkUsernameAvailability() {
        guard !username.isEmpty && username.count >= 3 else {
            isUsernameAvailable = true
            return
        }

        isCheckingUsername = true

        // Debounce the check
        Task {
            try? await Task.sleep(nanoseconds: 500_000_000)

            // TODO: Call Convex to check username availability
            // let available = try await convexService.checkUsername(username)

            // For demo, assume available
            isUsernameAvailable = true
            isCheckingUsername = false
        }
    }

    private func createProfile() async {
        isLoading = true
        errorMessage = nil

        // Create user in AppState
        appState.createUser(
            name: displayName,
            username: username,
            color: selectedColor.rawValue
        )

        // Also save to UserDefaults for quick access
        UserDefaults.standard.set(selectedColor.rawValue, forKey: "user_avatar_color")
        UserDefaults.standard.set(displayName, forKey: "user_display_name")
        UserDefaults.standard.set(username, forKey: "user_username")

        // Mark onboarding as complete
        onComplete()

        isLoading = false
    }
}

#Preview {
    OnboardingView(onComplete: {})
        .environmentObject(AppState())
}
