import Foundation
import SwiftUI

@MainActor
class AppState: ObservableObject {
    // MARK: - Published State
    @Published var currentUser: User?
    @Published var friends: [Friend] = []
    @Published var bets: [Bet] = []
    @Published var tallies: [Tally] = []
    @Published var isOnboarded: Bool = false

    private let userDefaultsKey = "doubledown_data"

    // MARK: - Initialization

    init() {
        loadData()

        // Only create demo data if truly first launch (no onboarding complete)
        let hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "doubledown_onboarding_complete")
        if currentUser == nil && !hasCompletedOnboarding {
            setupDemoData()
        }
    }

    // MARK: - User Management

    func createUser(name: String, username: String, color: String) {
        let user = User(name: name, username: username, avatarColor: color)
        currentUser = user
        isOnboarded = true
        saveData()
    }

    func updateUser(name: String? = nil, username: String? = nil, color: String? = nil) {
        guard var user = currentUser else { return }
        if let name = name { user.name = name }
        if let username = username { user.username = username }
        if let color = color { user.avatarColor = color }
        currentUser = user
        saveData()
    }

    // MARK: - Friend Management

    func addFriend(_ user: User) {
        let friend = Friend(user: user, status: .accepted)
        friends.append(friend)

        // Initialize tally
        if let currentUser = currentUser {
            let tally = Tally(user1Id: currentUser.id, user2Id: user.id)
            tallies.append(tally)
        }
        saveData()
    }

    func removeFriend(_ friend: Friend) {
        friends.removeAll { $0.id == friend.id }
        tallies.removeAll { $0.user1Id == friend.user.id || $0.user2Id == friend.user.id }
        saveData()
    }

    func getFriend(by id: UUID) -> Friend? {
        friends.first { $0.user.id == id }
    }

    func getAcceptedFriends() -> [Friend] {
        friends.filter { $0.status == .accepted }
    }

    // MARK: - Bet Management

    func createBet(opponentId: UUID, description: String, amount: Double, expiresAt: Date? = nil) {
        guard let currentUser = currentUser else { return }

        let bet = Bet(
            creatorId: currentUser.id,
            opponentId: opponentId,
            description: description,
            amount: amount,
            status: .active,
            expiresAt: expiresAt
        )
        bets.append(bet)
        saveData()
    }

    func acceptBet(_ bet: Bet) {
        guard let index = bets.firstIndex(where: { $0.id == bet.id }) else { return }
        bets[index].status = .active
        saveData()
    }

    func declineBet(_ bet: Bet) {
        guard let index = bets.firstIndex(where: { $0.id == bet.id }) else { return }
        bets[index].status = .declined
        saveData()
    }

    func resolveBet(_ bet: Bet, winnerId: UUID) {
        guard let index = bets.firstIndex(where: { $0.id == bet.id }) else { return }

        var updatedBet = bets[index]
        updatedBet.winnerId = winnerId
        updatedBet.status = .completed
        updatedBet.resolvedAt = Date()
        bets[index] = updatedBet

        // Update tally
        updateTally(for: updatedBet)
        saveData()
    }

    func cancelBet(_ bet: Bet) {
        guard let index = bets.firstIndex(where: { $0.id == bet.id }) else { return }
        bets[index].status = .cancelled
        saveData()
    }

    func getBets(with friendId: UUID) -> [Bet] {
        bets.filter { $0.creatorId == friendId || $0.opponentId == friendId }
    }

    func getActiveBets() -> [Bet] {
        bets.filter { $0.status == .active || $0.status == .pending }
    }

    func getCompletedBets() -> [Bet] {
        bets.filter { $0.status == .completed }
    }

    func getPendingBets() -> [Bet] {
        bets.filter { $0.status == .pending }
    }

    // MARK: - Tally Management

    private func updateTally(for bet: Bet) {
        guard let winnerId = bet.winnerId else { return }

        let loserId = winnerId == bet.creatorId ? bet.opponentId : bet.creatorId

        // Find or create tally
        if let index = tallies.firstIndex(where: {
            ($0.user1Id == winnerId && $0.user2Id == loserId) ||
            ($0.user1Id == loserId && $0.user2Id == winnerId)
        }) {
            var tally = tallies[index]

            if winnerId == tally.user1Id {
                tally.user1Wins += 1
                tally.user1Earnings += bet.amount
                tally.user2Earnings -= bet.amount
            } else {
                tally.user2Wins += 1
                tally.user2Earnings += bet.amount
                tally.user1Earnings -= bet.amount
            }
            tally.totalBets += 1
            tallies[index] = tally
        }
    }

    func getTally(with friendId: UUID) -> Tally? {
        guard let currentUser = currentUser else { return nil }
        return tallies.first {
            ($0.user1Id == currentUser.id && $0.user2Id == friendId) ||
            ($0.user1Id == friendId && $0.user2Id == currentUser.id)
        }
    }

    // MARK: - Stats

    func totalWins() -> Int {
        guard let currentUser = currentUser else { return 0 }
        return tallies.reduce(0) { $0 + $1.winsFor(userId: currentUser.id) }
    }

    func totalLosses() -> Int {
        guard let currentUser = currentUser else { return 0 }
        return tallies.reduce(0) { sum, tally in
            let opponentId = tally.user1Id == currentUser.id ? tally.user2Id : tally.user1Id
            return sum + tally.winsFor(userId: opponentId)
        }
    }

    func totalEarnings() -> Double {
        guard let currentUser = currentUser else { return 0 }
        return tallies.reduce(0) { $0 + $1.earningsFor(userId: currentUser.id) }
    }

    func totalBetsCount() -> Int {
        tallies.reduce(0) { $0 + $1.totalBets }
    }

    func winRate() -> Double {
        let wins = totalWins()
        let losses = totalLosses()
        let total = wins + losses
        guard total > 0 else { return 0 }
        return Double(wins) / Double(total)
    }

    // MARK: - Leaderboard

    func getLeaderboard() -> [(friend: Friend, earnings: Double)] {
        guard let currentUser = currentUser else { return [] }

        return friends.compactMap { friend -> (Friend, Double)? in
            guard let tally = getTally(with: friend.user.id) else { return nil }

            // Friend's earnings against current user (negative means current user is winning)
            let friendEarnings = tally.user1Id == currentUser.id
                ? tally.user2Earnings
                : tally.user1Earnings

            return (friend, friendEarnings)
        }
        .sorted { $0.1 > $1.1 }
    }

    // MARK: - Persistence

    private func saveData() {
        let data = AppData(
            currentUser: currentUser,
            friends: friends,
            bets: bets,
            tallies: tallies,
            isOnboarded: isOnboarded
        )

        if let encoded = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(encoded, forKey: userDefaultsKey)
        }
    }

    private func loadData() {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey),
              let decoded = try? JSONDecoder().decode(AppData.self, from: data) else {
            return
        }

        currentUser = decoded.currentUser
        friends = decoded.friends
        bets = decoded.bets
        tallies = decoded.tallies
        isOnboarded = decoded.isOnboarded
    }

    // MARK: - Demo Data

    private func setupDemoData() {
        // Create current user
        let user = User(
            name: "You",
            username: "player1",
            avatarColor: "blue"
        )
        currentUser = user

        // Create demo friends
        let friend1 = User(name: "Alex Chen", username: "alex_bets", avatarColor: "green")
        let friend2 = User(name: "Jordan Kim", username: "j_money", avatarColor: "purple")
        let friend3 = User(name: "Sam Taylor", username: "lucky_sam", avatarColor: "orange")

        friends = [
            Friend(user: friend1, status: .accepted),
            Friend(user: friend2, status: .accepted),
            Friend(user: friend3, status: .accepted)
        ]

        // Create tallies
        tallies = [
            Tally(user1Id: user.id, user2Id: friend1.id, user1Wins: 5, user2Wins: 3, user1Earnings: 12.0, user2Earnings: -12.0, totalBets: 8),
            Tally(user1Id: user.id, user2Id: friend2.id, user1Wins: 2, user2Wins: 4, user1Earnings: -8.0, user2Earnings: 8.0, totalBets: 6),
            Tally(user1Id: user.id, user2Id: friend3.id, user1Wins: 7, user2Wins: 7, user1Earnings: 0.0, user2Earnings: 0.0, totalBets: 14)
        ]

        // Create some sample bets
        bets = [
            Bet(creatorId: user.id, opponentId: friend1.id, description: "I'll see more red cars in the next 10 mins", amount: 1.0, status: .active),
            Bet(creatorId: friend2.id, opponentId: user.id, description: "Next song on shuffle is a banger", amount: 2.0, status: .active),
            Bet(creatorId: user.id, opponentId: friend3.id, description: "We'll get there before 3pm", amount: 5.0, status: .completed, winnerId: user.id, resolvedAt: Date().addingTimeInterval(-86400))
        ]

        isOnboarded = true
        saveData()
    }

    func resetData() {
        currentUser = nil
        friends = []
        bets = []
        tallies = []
        isOnboarded = false
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
        setupDemoData()
    }
}

// MARK: - Persistence Model
struct AppData: Codable {
    let currentUser: User?
    let friends: [Friend]
    let bets: [Bet]
    let tallies: [Tally]
    let isOnboarded: Bool
}
