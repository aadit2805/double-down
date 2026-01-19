import SwiftUI
import Clerk

struct AppAuthView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: Spacing.xxl) {
                Spacer()

                // Logo and Title
                header

                // Clerk's built-in auth view
                AuthView()

                Spacer()
            }
            .background(Color.appBackground)
            .navigationBarHidden(true)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: Spacing.md) {
            // App icon
            ZStack {
                Circle()
                    .fill(Color.brand.opacity(0.15))
                    .frame(width: 80, height: 80)

                Image(systemName: "dice.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(Color.brand)
            }

            Text("Double Down")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(Color.textPrimary)

            Text("Friendly wagers, tracked.")
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
        }
    }
}

#Preview {
    AppAuthView()
}
