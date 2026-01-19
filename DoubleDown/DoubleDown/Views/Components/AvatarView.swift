import SwiftUI

struct AvatarView: View {
    let name: String
    let color: Color
    var size: CGFloat = 44

    private var initials: String {
        let words = name.split(separator: " ")
        if words.count >= 2 {
            return String(words[0].prefix(1) + words[1].prefix(1)).uppercased()
        } else if let first = words.first, first.count >= 2 {
            return String(first.prefix(2)).uppercased()
        } else if let first = words.first {
            return String(first.prefix(1)).uppercased()
        }
        return "?"
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.15))
                .frame(width: size, height: size)

            Circle()
                .stroke(color.opacity(0.3), lineWidth: size > 60 ? 2 : 1)
                .frame(width: size, height: size)

            Text(initials)
                .font(.system(size: size * 0.36, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
        }
        .accessibilityLabel(name)
    }
}

#Preview("AvatarView") {
    VStack(spacing: Spacing.lg) {
        HStack(spacing: Spacing.lg) {
            AvatarView(name: "John Doe", color: .blue, size: 50)
            AvatarView(name: "Sarah", color: .green, size: 50)
            AvatarView(name: "Mike Brown", color: .red, size: 50)
            AvatarView(name: "A", color: .purple, size: 50)
        }

        HStack(spacing: Spacing.lg) {
            AvatarView(name: "You", color: .orange, size: 32)
            AvatarView(name: "Alex Kim", color: .teal, size: 32)
        }

        HStack(spacing: Spacing.lg) {
            AvatarView(name: "Large Avatar", color: .indigo, size: 80)
        }
    }
    .padding()
    .background(Color.appBackground)
}
