import Foundation
import SwiftUI
import Clerk

// MARK: - Auth State
enum AuthState: Equatable {
    case loading           // Checking session
    case unauthenticated   // Show auth screen
    case authenticated     // Show main app
    case onboarding        // First-time user setup (username, color)
}

// MARK: - Auth Error
enum AuthError: LocalizedError {
    case signInFailed(String)
    case signUpFailed(String)
    case signOutFailed(String)
    case sessionExpired
    case networkError
    case unknown

    var errorDescription: String? {
        switch self {
        case .signInFailed(let message): return "Sign in failed: \(message)"
        case .signUpFailed(let message): return "Sign up failed: \(message)"
        case .signOutFailed(let message): return "Sign out failed: \(message)"
        case .sessionExpired: return "Your session has expired. Please sign in again."
        case .networkError: return "Network error. Please check your connection."
        case .unknown: return "An unknown error occurred."
        }
    }
}

// MARK: - Auth Service
@MainActor
class AuthService: ObservableObject {
    static let shared = AuthService()

    @Published private(set) var state: AuthState = .loading
    @Published private(set) var error: AuthError?

    private let onboardingKey = "doubledown_onboarding_complete"

    private init() {
        // Start observing Clerk state changes
        Task {
            await observeClerkState()
        }
    }

    // MARK: - Clerk State Observation

    /// Observe Clerk's session state and update our auth state accordingly
    private func observeClerkState() async {
        // Check initial state after a brief delay to let Clerk load
        try? await Task.sleep(nanoseconds: 500_000_000)
        updateStateFromClerk()

        // Set up a timer to periodically check Clerk state
        // (Clerk SDK should provide better observation, but this works for now)
        Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateStateFromClerk()
            }
        }
    }

    /// Update our state based on Clerk's current user
    private func updateStateFromClerk() {
        if let user = Clerk.shared.user {
            // User is signed in
            let hasCompletedOnboarding = UserDefaults.standard.bool(forKey: onboardingKey)

            if hasCompletedOnboarding {
                state = .authenticated
            } else {
                state = .onboarding
            }
        } else if Clerk.shared.session != nil {
            // Has session but no user (shouldn't happen, but handle it)
            state = .loading
        } else {
            // No user, no session
            state = .unauthenticated
        }
    }

    // MARK: - Current User

    /// Get the current Clerk user
    var currentUser: User? {
        guard let clerkUser = Clerk.shared.user else { return nil }

        // Create a deterministic UUID from Clerk's string ID
        let clerkIdData = Data(clerkUser.id.utf8)
        let uuid = UUID(uuidString: String(clerkUser.id.prefix(36))) ?? UUID(uuid: (
            clerkIdData.count > 0 ? clerkIdData[0] : 0,
            clerkIdData.count > 1 ? clerkIdData[1] : 0,
            clerkIdData.count > 2 ? clerkIdData[2] : 0,
            clerkIdData.count > 3 ? clerkIdData[3] : 0,
            clerkIdData.count > 4 ? clerkIdData[4] : 0,
            clerkIdData.count > 5 ? clerkIdData[5] : 0,
            clerkIdData.count > 6 ? clerkIdData[6] : 0,
            clerkIdData.count > 7 ? clerkIdData[7] : 0,
            clerkIdData.count > 8 ? clerkIdData[8] : 0,
            clerkIdData.count > 9 ? clerkIdData[9] : 0,
            clerkIdData.count > 10 ? clerkIdData[10] : 0,
            clerkIdData.count > 11 ? clerkIdData[11] : 0,
            clerkIdData.count > 12 ? clerkIdData[12] : 0,
            clerkIdData.count > 13 ? clerkIdData[13] : 0,
            clerkIdData.count > 14 ? clerkIdData[14] : 0,
            clerkIdData.count > 15 ? clerkIdData[15] : 0
        ))

        // Build display name from available properties
        var displayName = "User"
        if let first = clerkUser.firstName {
            displayName = first
            if let last = clerkUser.lastName {
                displayName = "\(first) \(last)"
            }
        }

        // Get username from Clerk or derive from email
        let username: String
        if let clerkUsername = clerkUser.username {
            username = clerkUsername
        } else if let email = clerkUser.primaryEmailAddress?.emailAddress {
            username = email.components(separatedBy: "@").first ?? "user"
        } else {
            username = "user"
        }

        return User(
            id: uuid,
            name: displayName,
            username: username,
            avatarColor: UserDefaults.standard.string(forKey: "user_avatar_color") ?? "blue"
        )
    }

    /// Get the current user's email
    var currentUserEmail: String? {
        Clerk.shared.user?.primaryEmailAddress?.emailAddress
    }

    /// Get the current user's profile image URL
    var currentUserImageUrl: String? {
        Clerk.shared.user?.imageUrl
    }

    /// Get the Clerk user ID (string)
    var clerkUserId: String? {
        Clerk.shared.user?.id
    }

    // MARK: - Session Token

    /// Get the current session token for Convex authentication
    func getSessionToken() async -> String? {
        return try? await Clerk.shared.session?.getToken()?.jwt
    }

    // MARK: - Sign Out

    /// Sign out the current user
    func signOut() async throws {
        do {
            try await Clerk.shared.signOut()
            UserDefaults.standard.removeObject(forKey: onboardingKey)
            state = .unauthenticated
        } catch {
            self.error = .signOutFailed(error.localizedDescription)
            throw error
        }
    }

    // MARK: - Onboarding

    /// Mark onboarding as complete
    func completeOnboarding(avatarColor: String) {
        UserDefaults.standard.set(true, forKey: onboardingKey)
        UserDefaults.standard.set(avatarColor, forKey: "user_avatar_color")
        state = .authenticated
    }

    /// Check if onboarding is complete
    var hasCompletedOnboarding: Bool {
        UserDefaults.standard.bool(forKey: onboardingKey)
    }
}
