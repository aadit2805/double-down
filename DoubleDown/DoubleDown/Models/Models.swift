import Foundation
import SwiftUI

// MARK: - User Model
struct User: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var username: String
    var avatarColor: String
    var createdAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        username: String,
        avatarColor: String = "blue",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.username = username
        self.avatarColor = avatarColor
        self.createdAt = createdAt
    }

    var color: Color {
        AvatarColor(rawValue: avatarColor)?.color ?? .blue
    }

    static let avatarColors = AvatarColor.allColors
}

// MARK: - Friend Model
struct Friend: Identifiable, Codable {
    let id: UUID
    let user: User
    var status: FriendStatus
    var createdAt: Date

    init(id: UUID = UUID(), user: User, status: FriendStatus = .accepted, createdAt: Date = Date()) {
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
        case .active: return "circle.fill"
        case .completed: return "checkmark"
        case .cancelled: return "xmark"
        case .declined: return "xmark"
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
    let icon: String
    let title: String
    let description: String
    let suggestedAmount: Double

    static let templates: [BetTemplate] = [
        BetTemplate(icon: "car.fill", title: "Car Count", description: "Count cars of a specific color", suggestedAmount: 1.0),
        BetTemplate(icon: "music.note", title: "Song Guess", description: "Name that song first", suggestedAmount: 2.0),
        BetTemplate(icon: "clock.fill", title: "Time Bet", description: "Guess the current time", suggestedAmount: 1.0),
        BetTemplate(icon: "thermometer.medium", title: "Temperature", description: "Bet on the weather", suggestedAmount: 1.0),
        BetTemplate(icon: "location.fill", title: "ETA Bet", description: "Predict arrival time", suggestedAmount: 5.0),
        BetTemplate(icon: "plus", title: "Custom", description: "Create your own", suggestedAmount: 1.0),
    ]
}
