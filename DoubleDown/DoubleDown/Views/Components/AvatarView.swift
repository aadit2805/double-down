import SwiftUI

struct AvatarView: View {
    let emoji: String
    let color: Color
    var size: CGFloat = 50

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [color, color.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)

            Text(emoji)
                .font(.system(size: size * 0.5))
        }
        .shadow(color: color.opacity(0.4), radius: size * 0.15, x: 0, y: size * 0.08)
    }
}

#Preview {
    HStack(spacing: 20) {
        AvatarView(emoji: "😎", color: .purple, size: 60)
        AvatarView(emoji: "🔥", color: .orange, size: 60)
        AvatarView(emoji: "💀", color: .blue, size: 60)
        AvatarView(emoji: "🎯", color: .green, size: 60)
    }
    .padding()
    .background(Color.black)
}
