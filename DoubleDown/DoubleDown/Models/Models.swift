import Foundation
import SwiftUI

// MARK: - User Model
struct User: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var username: String
    var avatarEmoji: String
    var avatarColor: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        username: String,
        avatarEmoji: String = "😎",
        avatarColor: String = "purple",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.username = username
        self.avatarEmoji = avatarEmoji
        self.avatarColor = avatarColor
        self.createdAt = createdAt
    }

    var color: Color {
        switch avatarColor {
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

    static let avatarColors = ["purple", "blue", "green", "orange", "pink", "red", "yellow", "teal"]
    static let avatarEmojis = ["😎", "🔥", "💀", "🎯", "🎲", "🃏", "👑", "💎", "🚀", "⚡️", "🌟", "🎰"]
}

// MARK: - Friend Model
struct Friend: Identifiable, Codable {
    let id: UUID
    let user: User
    var status: FriendStatus
    var createdAt: Date

    init(id: UUID = UUID(), user: User, status: FriendStatus = .pending, createdAt: Date = Date()) {
        self.id = id
        self.user = user
        self.status = status
        self.createdAt = createdAt
    }
}

enum FriendStatus: String, Codable {
    case pending
    case accepted
    case declined
}

// MARK: - Bet Model
struct Bet: Identifiable, Codable {
    let id: UUID
    let creatorId: UUID
    let opponentId: UUID
    var description: String
    var amount: Double
    var status: BetStatus
    var winnerId: UUID?
    var createdAt: Date
    var resolvedAt: Date?
    var expiresAt: Date?

    init(
        id: UUID = UUID(),
        creatorId: UUID,
        opponentId: UUID,
        description: String,
        amount: Double,
        status: BetStatus = .pending,
        winnerId: UUID? = nil,
        createdAt: Date = Date(),
        resolvedAt: Date? = nil,
        expiresAt: Date? = nil
    ) {
        self.id = id
        self.creatorId = creatorId
        self.opponentId = opponentId
        self.description = description
        self.amount = amount
        self.status = status
        self.winnerId = winnerId
        self.createdAt = createdAt
        self.resolvedAt = resolvedAt
        self.expiresAt = expiresAt
    }
}

enum BetStatus: String, Codable, CaseIterable {
    case pending = "Pending"
    case active = "Active"
    case completed = "Completed"
    case cancelled = "Cancelled"
    case declined = "Declined"

    var color: Color {
        switch self {
        case .pending: return .orange
        case .active: return .blue
        case .completed: return .green
        case .cancelled: return .gray
        case .declined: return .red
        }
    }

    var icon: String {
        switch self {
        case .pending: return "clock"
        case .active: return "flame"
        case .completed: return "checkmark.circle"
        case .cancelled: return "xmark.circle"
        case .declined: return "hand.thumbsdown"
        }
    }
}

// MARK: - Tally Model (Running score between two users)
struct Tally: Identifiable, Codable {
    let id: UUID
    let user1Id: UUID
    let user2Id: UUID
    var user1Wins: Int
    var user2Wins: Int
    var user1Earnings: Double
    var user2Earnings: Double
    var totalBets: Int

    init(
        id: UUID = UUID(),
        user1Id: UUID,
        user2Id: UUID,
        user1Wins: Int = 0,
        user2Wins: Int = 0,
        user1Earnings: Double = 0,
        user2Earnings: Double = 0,
        totalBets: Int = 0
    ) {
        self.id = id
        self.user1Id = user1Id
        self.user2Id = user2Id
        self.user1Wins = user1Wins
        self.user2Wins = user2Wins
        self.user1Earnings = user1Earnings
        self.user2Earnings = user2Earnings
        self.totalBets = totalBets
    }

    func winsFor(userId: UUID) -> Int {
        if userId == user1Id { return user1Wins }
        if userId == user2Id { return user2Wins }
        return 0
    }

    func earningsFor(userId: UUID) -> Double {
        if userId == user1Id { return user1Earnings }
        if userId == user2Id { return user2Earnings }
        return 0
    }
}

// MARK: - Quick Bet Templates
struct BetTemplate: Identifiable {
    let id = UUID()
    let emoji: String
    let title: String
    let description: String
    let suggestedAmount: Double

    static let templates: [BetTemplate] = [
        BetTemplate(emoji: "🚗", title: "Car Count", description: "I'll see more {color} cars in the next {time}", suggestedAmount: 1.0),
        BetTemplate(emoji: "🎵", title: "Song Guess", description: "I can name this song before you", suggestedAmount: 2.0),
        BetTemplate(emoji: "⏱️", title: "Time Check", description: "It's past {time} right now", suggestedAmount: 1.0),
        BetTemplate(emoji: "🌡️", title: "Temperature", description: "It's {warmer/colder} than {temp} outside", suggestedAmount: 1.0),
        BetTemplate(emoji: "📍", title: "ETA Bet", description: "We'll arrive in under {time} minutes", suggestedAmount: 5.0),
        BetTemplate(emoji: "🎯", title: "Custom Bet", description: "Create your own bet", suggestedAmount: 1.0),
    ]
}
