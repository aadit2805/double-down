import { defineSchema, defineTable } from "convex/server";
import { v } from "convex/values";

export default defineSchema({
  users: defineTable({
    clerkId: v.string(), // Clerk user ID
    username: v.string(), // Unique @handle
    displayName: v.string(),
    avatarColor: v.string(), // blue, green, orange, etc.
    createdAt: v.number(),
  })
    .index("by_clerk_id", ["clerkId"])
    .index("by_username", ["username"]),

  friendships: defineTable({
    userId1: v.id("users"), // Requester
    userId2: v.id("users"), // Recipient
    status: v.string(), // pending, accepted, declined
    createdAt: v.number(),
  })
    .index("by_user1", ["userId1"])
    .index("by_user2", ["userId2"])
    .index("by_users", ["userId1", "userId2"]),

  bets: defineTable({
    creatorId: v.id("users"),
    opponentId: v.id("users"),
    description: v.string(),
    amount: v.number(),
    status: v.string(), // pending, active, completed, cancelled
    winnerId: v.optional(v.id("users")),
    createdAt: v.number(),
    resolvedAt: v.optional(v.number()),
    expiresAt: v.optional(v.number()),
  })
    .index("by_creator", ["creatorId"])
    .index("by_opponent", ["opponentId"])
    .index("by_status", ["status"]),

  tallies: defineTable({
    user1Id: v.id("users"),
    user2Id: v.id("users"),
    user1Wins: v.number(),
    user2Wins: v.number(),
    user1Earnings: v.number(),
    user2Earnings: v.number(),
    totalBets: v.number(),
  }).index("by_users", ["user1Id", "user2Id"]),
});
