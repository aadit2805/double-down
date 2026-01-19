import SwiftUI
import Clerk

@main
struct DoubleDownApp: App {
    @StateObject private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .task {
                    Clerk.shared.configure(publishableKey: Secrets.clerkPublishableKey)
                    try? await Clerk.shared.load()
                }
        }
    }
}

// MARK: - Root View (Auth Gate)
struct RootView: View {
    @EnvironmentObject var appState: AppState
    @AppStorage("doubledown_onboarding_complete") private var hasCompletedOnboarding = false
    @State private var isSignedIn = false
    @State private var isLoading = true
    @State private var showAuthSheet = false

    var body: some View {
        ZStack {
            if isLoading {
                loadingView
            } else if isSignedIn {
                if hasCompletedOnboarding {
                    ContentView()
                } else {
                    OnboardingView(onComplete: {
                        hasCompletedOnboarding = true
                    })
                }
            } else {
                // Landing screen with sign in button
                landingView
            }
        }
        .animation(.easeInOut(duration: 0.3), value: isSignedIn)
        .animation(.easeInOut(duration: 0.3), value: hasCompletedOnboarding)
        .sheet(isPresented: $showAuthSheet, onDismiss: {
            // Check auth state when sheet dismisses
            checkAuthState()
        }) {
            AuthView()
        }
        .task {
            // Initial delay to let Clerk load
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            checkAuthState()
        }
    }

    private func checkAuthState() {
        isSignedIn = Clerk.shared.user != nil || Clerk.shared.session != nil
        isLoading = false
        print("Auth check - user: \(Clerk.shared.user != nil), session: \(Clerk.shared.session != nil)")
    }

    private var landingView: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()

            VStack(spacing: Spacing.xxl) {
                Spacer()

                // Logo
                VStack(spacing: Spacing.md) {
                    ZStack {
                        Circle()
                            .fill(Color.brand.opacity(0.15))
                            .frame(width: 100, height: 100)

                        Image(systemName: "dice.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(Color.brand)
                    }

                    Text("Double Down")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(Color.textPrimary)

                    Text("Friendly wagers, tracked.")
                        .font(.subheadline)
                        .foregroundStyle(Color.textSecondary)
                }

                Spacer()

                // Sign in button
                Button {
                    showAuthSheet = true
                } label: {
                    Text("Get Started")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.md)
                        .background(Color.brand)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: Radius.md))
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.xxl)
            }
        }
    }

    private var loadingView: some View {
        ZStack {
            Color.appBackground
                .ignoresSafeArea()

            VStack(spacing: Spacing.lg) {
                Image(systemName: "dice.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.brand)

                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: Color.brand))
            }
        }
    }
}

#Preview {
    RootView()
        .environmentObject(AppState())
}
