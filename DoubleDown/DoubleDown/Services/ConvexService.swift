import Foundation
import SwiftUI

// MARK: - Convex Configuration
private let convexDeploymentUrl = Secrets.convexDeploymentURL

// MARK: - Convex Document ID
struct ConvexId: Hashable, Codable, CustomStringConvertible {
    let tableName: String
    let id: String

    var description: String { id }

    init(table: String, id: String) {
        self.tableName = table
        self.id = id
    }
}

// MARK: - Convex Service
@MainActor
class ConvexService: ObservableObject {
    static let shared = ConvexService()

    private var authService: AuthService { AuthService.shared }

    // MARK: - Realtime Subscriptions

    // Users
    @Published private(set) var currentConvexUser: ConvexUser?
    @Published private(set) var users: [ConvexUser] = []

    // Friends
    @Published private(set) var friendships: [ConvexFriendship] = []
    @Published private(set) var pendingFriendRequests: [ConvexFriendship] = []

    // Bets
    @Published private(set) var bets: [ConvexBet] = []
    @Published private(set) var activeBets: [ConvexBet] = []
    @Published private(set) var pendingBets: [ConvexBet] = []

    // Tallies
    @Published private(set) var tallies: [ConvexTally] = []

    // Connection state
    @Published private(set) var isConnected = false
    @Published private(set) var error: Error?

    private init() {}

    // MARK: - Connection

    /// Connect to Convex with authentication
    func connect() async {
        guard let token = await authService.getSessionToken() else {
            error = ConvexError.notAuthenticated
            return
        }

        // TODO: Replace with actual Convex client initialization
        // let client = ConvexClient(deploymentUrl: ConvexConfig.deploymentUrl)
        // try await client.setAuth(token: token)

        isConnected = true

        // Start subscriptions
        await subscribeToCurrentUser()
        await subscribeToFriendships()
        await subscribeToBets()
        await subscribeToTallies()
    }

    /// Disconnect from Convex
    func disconnect() {
        // TODO: Close Convex client connection
        isConnected = false
        currentConvexUser = nil
        friendships = []
        bets = []
        tallies = []
    }

    // MARK: - User Functions

    /// Create a new user after onboarding
    func createUser(username: String, displayName: String, avatarColor: String) async throws {
        guard let clerkId = authService.clerkUserId else {
            throw ConvexError.notAuthenticated
        }

        // TODO: Call Convex mutation
        // await convex.mutation("users:create", [
        //     "clerkId": clerkId,
        //     "username": username,
        //     "displayName": displayName,
        //     "avatarColor": avatarColor
        // ])

        // For demo, create mock user
        let user = ConvexUser(
            id: ConvexId(table: "users", id: UUID().uuidString),
            clerkId: clerkId,
            username: username,
            displayName: displayName,
            avatarColor: avatarColor,
            createdAt: Date()
        )
        currentConvexUser = user
    }

    /// Update user profile
    func updateUser(displayName: String?, avatarColor: String?) async throws {
        guard let userId = currentConvexUser?.id else {
            throw ConvexError.userNotFound
        }

        // TODO: Call Convex mutation
        // await convex.mutation("users:update", [...])

        if var user = currentConvexUser {
            if let displayName = displayName { user.displayName = displayName }
            if let avatarColor = avatarColor { user.avatarColor = avatarColor }
            currentConvexUser = user
        }
    }

    /// Search users by username
    func searchUsers(query: String) async throws -> [ConvexUser] {
        // TODO: Call Convex query
        // return await convex.query("users:search", ["query": query])

        // For demo, return empty
        return []
    }

    /// Get user by username
    func getUserByUsername(_ username: String) async throws -> ConvexUser? {
        // TODO: Call Convex query
        return nil
    }

    // MARK: - Friendship Functions

    /// Send a friend request
    func sendFriendRequest(to userId: ConvexId) async throws {
        guard let currentUserId = currentConvexUser?.id else {
            throw ConvexError.notAuthenticated
        }

        // TODO: Call Convex mutation
        // await convex.mutation("friends:sendRequest", [...])

        let friendship = ConvexFriendship(
            id: ConvexId(table: "friendships", id: UUID().uuidString),
            userId1: currentUserId,
            userId2: userId,
            status: .pending,
            createdAt: Date()
        )
        friendships.append(friendship)
    }

    /// Accept a friend request
    func acceptFriendRequest(_ friendshipId: ConvexId) async throws {
        // TODO: Call Convex mutation
        if let index = friendships.firstIndex(where: { $0.id == friendshipId }) {
            friendships[index].status = .accepted
        }
    }

    /// Decline a friend request
    func declineFriendRequest(_ friendshipId: ConvexId) async throws {
        // TODO: Call Convex mutation
        if let index = friendships.firstIndex(where: { $0.id == friendshipId }) {
            friendships[index].status = .declined
        }
    }

    /// Remove a friend
    func removeFriend(_ friendshipId: ConvexId) async throws {
        // TODO: Call Convex mutation
        friendships.removeAll { $0.id == friendshipId }
    }

    // MARK: - Bet Functions

    /// Create a new bet
    func createBet(opponentId: ConvexId, description: String, amount: Double, expiresAt: Date?) async throws {
        guard let creatorId = currentConvexUser?.id else {
            throw ConvexError.notAuthenticated
        }

        // TODO: Call Convex mutation

        let bet = ConvexBet(
            id: ConvexId(table: "bets", id: UUID().uuidString),
            creatorId: creatorId,
            opponentId: opponentId,
            description: description,
            amount: amount,
            status: .active,
            winnerId: nil,
            createdAt: Date(),
            resolvedAt: nil,
            expiresAt: expiresAt
        )
        bets.append(bet)
        activeBets.append(bet)
    }

    /// Accept a bet
    func acceptBet(_ betId: ConvexId) async throws {
        // TODO: Call Convex mutation
        if let index = bets.firstIndex(where: { $0.id == betId }) {
            bets[index].status = .active
        }
    }

    /// Decline a bet
    func declineBet(_ betId: ConvexId) async throws {
        // TODO: Call Convex mutation
        if let index = bets.firstIndex(where: { $0.id == betId }) {
            bets[index].status = .cancelled
        }
    }

    /// Resolve a bet
    func resolveBet(_ betId: ConvexId, winnerId: ConvexId) async throws {
        // TODO: Call Convex mutation
        if let index = bets.firstIndex(where: { $0.id == betId }) {
            bets[index].status = .completed
            bets[index].winnerId = winnerId
            bets[index].resolvedAt = Date()
        }
    }

    /// Cancel a bet
    func cancelBet(_ betId: ConvexId) async throws {
        // TODO: Call Convex mutation
        if let index = bets.firstIndex(where: { $0.id == betId }) {
            bets[index].status = .cancelled
        }
    }

    // MARK: - Tally Functions

    /// Get tally between current user and another user
    func getTally(with userId: ConvexId) -> ConvexTally? {
        guard let currentUserId = currentConvexUser?.id else { return nil }
        return tallies.first {
            ($0.users.user1 == currentUserId && $0.users.user2 == userId) ||
            ($0.users.user1 == userId && $0.users.user2 == currentUserId)
        }
    }

    // MARK: - Subscriptions (Realtime)

    private func subscribeToCurrentUser() async {
        // TODO: Subscribe to current user document
        // convex.subscribe("users:getCurrent") { user in
        //     self.currentConvexUser = user
        // }
    }

    private func subscribeToFriendships() async {
        // TODO: Subscribe to friendships
        // convex.subscribe("friends:list") { friendships in
        //     self.friendships = friendships.filter { $0.status == .accepted }
        //     self.pendingFriendRequests = friendships.filter { $0.status == .pending }
        // }
    }

    private func subscribeToBets() async {
        // TODO: Subscribe to bets
        // convex.subscribe("bets:list") { bets in
        //     self.bets = bets
        //     self.activeBets = bets.filter { $0.status == .active }
        //     self.pendingBets = bets.filter { $0.status == .pending }
        // }
    }

    private func subscribeToTallies() async {
        // TODO: Subscribe to tallies
        // convex.subscribe("tallies:list") { tallies in
        //     self.tallies = tallies
        // }
    }
}

// MARK: - Convex Errors
enum ConvexError: LocalizedError {
    case notAuthenticated
    case userNotFound
    case connectionFailed
    case queryFailed(String)
    case mutationFailed(String)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated: return "Not authenticated"
        case .userNotFound: return "User not found"
        case .connectionFailed: return "Failed to connect to Convex"
        case .queryFailed(let msg): return "Query failed: \(msg)"
        case .mutationFailed(let msg): return "Mutation failed: \(msg)"
        }
    }
}

// MARK: - Convex Models

struct ConvexUser: Identifiable, Equatable {
    let id: ConvexId
    let clerkId: String
    var username: String
    var displayName: String
    var avatarColor: String
    let createdAt: Date

    var color: Color {
        AvatarColor(rawValue: avatarColor)?.color ?? .blue
    }
}

struct ConvexFriendship: Identifiable, Equatable {
    let id: ConvexId
    let userId1: ConvexId
    let userId2: ConvexId
    var status: FriendshipStatus
    let createdAt: Date
}

enum FriendshipStatus: String, Codable {
    case pending
    case accepted
    case declined
}

struct ConvexBet: Identifiable, Equatable {
    let id: ConvexId
    let creatorId: ConvexId
    let opponentId: ConvexId
    var description: String
    var amount: Double
    var status: ConvexBetStatus
    var winnerId: ConvexId?
    let createdAt: Date
    var resolvedAt: Date?
    var expiresAt: Date?
}

enum ConvexBetStatus: String, Codable {
    case pending
    case active
    case completed
    case cancelled

    var color: Color {
        switch self {
        case .pending: return .orange
        case .active: return .blue
        case .completed: return .green
        case .cancelled: return .gray
        }
    }

    var icon: String {
        switch self {
        case .pending: return "clock"
        case .active: return "circle.fill"
        case .completed: return "checkmark"
        case .cancelled: return "xmark"
        }
    }
}

struct ConvexTally: Identifiable, Equatable {
    let id: ConvexId
    let users: TallyUsers
    var user1Wins: Int
    var user2Wins: Int
    var user1Earnings: Double
    var user2Earnings: Double
    var totalBets: Int

    func winsFor(userId: ConvexId) -> Int {
        if userId == users.user1 { return user1Wins }
        if userId == users.user2 { return user2Wins }
        return 0
    }

    func earningsFor(userId: ConvexId) -> Double {
        if userId == users.user1 { return user1Earnings }
        if userId == users.user2 { return user2Earnings }
        return 0
    }
}

struct TallyUsers: Equatable, Codable {
    let user1: ConvexId
    let user2: ConvexId
}
