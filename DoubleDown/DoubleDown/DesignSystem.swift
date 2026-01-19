import SwiftUI
import UIKit

// MARK: - Color Palette (iOS System Colors)
extension Color {
    // Backgrounds
    static let appBackground = Color(UIColor.systemBackground)
    static let secondaryBackground = Color(UIColor.secondarySystemBackground)
    static let tertiaryBackground = Color(UIColor.tertiarySystemBackground)

    // Text
    static let textPrimary = Color(UIColor.label)
    static let textSecondary = Color(UIColor.secondaryLabel)
    static let textTertiary = Color(UIColor.tertiaryLabel)

    // Brand - single accent color
    static let brand = Color.blue

    // Semantic
    static let positive = Color.green
    static let negative = Color.red

    // Surfaces
    static let separatorColor = Color(UIColor.separator)
    static let cardBackground = Color(UIColor.secondarySystemBackground)
    static let cardBorder = Color(UIColor.separator)
}

// MARK: - Spacing System (8pt grid)
enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

// MARK: - Corner Radius
enum Radius {
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
}

// MARK: - Typography Modifiers
extension View {
    // Headlines
    func screenTitle() -> some View {
        self.font(.largeTitle.weight(.bold))
    }

    func sectionHeader() -> some View {
        self.font(.title2.weight(.semibold))
    }

    func cardTitle() -> some View {
        self.font(.headline)
    }

    // Body
    func bodyPrimary() -> some View {
        self.font(.body)
    }

    func bodySecondary() -> some View {
        self.font(.subheadline)
    }

    func caption() -> some View {
        self.font(.caption)
    }

    // Numbers
    func amountStyle() -> some View {
        self.font(.system(.title, design: .rounded).weight(.semibold))
    }

    func scoreStyle() -> some View {
        self.font(.system(.body, design: .monospaced))
    }
}

// MARK: - Card Style View Modifier
struct CardStyle: ViewModifier {
    var padding: CGFloat = Spacing.lg

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color.secondaryBackground)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
    }
}

extension View {
    func cardStyle(padding: CGFloat = Spacing.lg) -> some View {
        modifier(CardStyle(padding: padding))
    }
}

// MARK: - Primary Button Style
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.md)
            .background(Color.brand)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .opacity(configuration.isPressed ? 0.8 : 1.0)
    }
}

// MARK: - Secondary Button Style
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.md)
            .background(Color.secondaryBackground)
            .foregroundStyle(Color.brand)
            .clipShape(RoundedRectangle(cornerRadius: Radius.md))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.md)
                    .stroke(Color.brand, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.8 : 1.0)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
}

// MARK: - Haptic Feedback
@MainActor
enum Haptics {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}

// MARK: - Avatar Colors (for user avatars)
enum AvatarColor: String, CaseIterable, Codable {
    case blue
    case green
    case orange
    case purple
    case pink
    case teal
    case indigo
    case mint

    var color: Color {
        switch self {
        case .blue: return .blue
        case .green: return .green
        case .orange: return .orange
        case .purple: return .purple
        case .pink: return .pink
        case .teal: return .teal
        case .indigo: return .indigo
        case .mint: return .mint
        }
    }

    static var allColors: [String] {
        AvatarColor.allCases.map { $0.rawValue }
    }
}
