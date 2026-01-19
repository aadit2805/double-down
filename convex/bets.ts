import { v } from "convex/values";
import { mutation, query } from "./_generated/server";

// Get all bets for current user
export const list = query({
  args: {},
  handler: async (ctx) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      return [];
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      return [];
    }

    // Get bets where current user is creator or opponent
    const createdBets = await ctx.db
      .query("bets")
      .withIndex("by_creator", (q) => q.eq("creatorId", currentUser._id))
      .collect();

    const receivedBets = await ctx.db
      .query("bets")
      .withIndex("by_opponent", (q) => q.eq("opponentId", currentUser._id))
      .collect();

    const allBets = [...createdBets, ...receivedBets];

    // Enrich with user data
    const enrichedBets = await Promise.all(
      allBets.map(async (bet) => {
        const creator = await ctx.db.get(bet.creatorId);
        const opponent = await ctx.db.get(bet.opponentId);
        const winner = bet.winnerId ? await ctx.db.get(bet.winnerId) : null;

        return {
          ...bet,
          creator,
          opponent,
          winner,
          isCreator: bet.creatorId === currentUser._id,
        };
      })
    );

    // Sort by creation date, newest first
    return enrichedBets.sort((a, b) => b.createdAt - a.createdAt);
  },
});

// Get active bets for current user
export const listActive = query({
  args: {},
  handler: async (ctx) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      return [];
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      return [];
    }

    const createdBets = await ctx.db
      .query("bets")
      .withIndex("by_creator", (q) => q.eq("creatorId", currentUser._id))
      .collect();

    const receivedBets = await ctx.db
      .query("bets")
      .withIndex("by_opponent", (q) => q.eq("opponentId", currentUser._id))
      .collect();

    const allBets = [...createdBets, ...receivedBets].filter(
      (bet) => bet.status === "active"
    );

    const enrichedBets = await Promise.all(
      allBets.map(async (bet) => {
        const creator = await ctx.db.get(bet.creatorId);
        const opponent = await ctx.db.get(bet.opponentId);

        return {
          ...bet,
          creator,
          opponent,
          isCreator: bet.creatorId === currentUser._id,
        };
      })
    );

    return enrichedBets.sort((a, b) => b.createdAt - a.createdAt);
  },
});

// Get bets with a specific friend
export const listWithFriend = query({
  args: { friendId: v.id("users") },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      return [];
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      return [];
    }

    const createdBets = await ctx.db
      .query("bets")
      .withIndex("by_creator", (q) => q.eq("creatorId", currentUser._id))
      .collect();

    const receivedBets = await ctx.db
      .query("bets")
      .withIndex("by_opponent", (q) => q.eq("opponentId", currentUser._id))
      .collect();

    const allBets = [...createdBets, ...receivedBets].filter(
      (bet) =>
        bet.creatorId === args.friendId || bet.opponentId === args.friendId
    );

    const enrichedBets = await Promise.all(
      allBets.map(async (bet) => {
        const creator = await ctx.db.get(bet.creatorId);
        const opponent = await ctx.db.get(bet.opponentId);
        const winner = bet.winnerId ? await ctx.db.get(bet.winnerId) : null;

        return {
          ...bet,
          creator,
          opponent,
          winner,
          isCreator: bet.creatorId === currentUser._id,
        };
      })
    );

    return enrichedBets.sort((a, b) => b.createdAt - a.createdAt);
  },
});

// Create a new bet
export const create = mutation({
  args: {
    opponentId: v.id("users"),
    description: v.string(),
    amount: v.number(),
    expiresAt: v.optional(v.number()),
  },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      throw new Error("Not authenticated");
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      throw new Error("User not found");
    }

    if (currentUser._id === args.opponentId) {
      throw new Error("Cannot create bet with yourself");
    }

    if (args.amount <= 0) {
      throw new Error("Amount must be positive");
    }

    const betId = await ctx.db.insert("bets", {
      creatorId: currentUser._id,
      opponentId: args.opponentId,
      description: args.description,
      amount: args.amount,
      status: "active",
      createdAt: Date.now(),
      expiresAt: args.expiresAt,
    });

    return betId;
  },
});

// Accept a bet
export const accept = mutation({
  args: { betId: v.id("bets") },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      throw new Error("Not authenticated");
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      throw new Error("User not found");
    }

    const bet = await ctx.db.get(args.betId);

    if (!bet) {
      throw new Error("Bet not found");
    }

    if (bet.opponentId !== currentUser._id) {
      throw new Error("Not authorized to accept this bet");
    }

    if (bet.status !== "pending") {
      throw new Error("Bet is not pending");
    }

    await ctx.db.patch(args.betId, { status: "active" });

    return args.betId;
  },
});

// Decline a bet
export const decline = mutation({
  args: { betId: v.id("bets") },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      throw new Error("Not authenticated");
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      throw new Error("User not found");
    }

    const bet = await ctx.db.get(args.betId);

    if (!bet) {
      throw new Error("Bet not found");
    }

    if (bet.opponentId !== currentUser._id) {
      throw new Error("Not authorized to decline this bet");
    }

    await ctx.db.patch(args.betId, { status: "cancelled" });

    return args.betId;
  },
});

// Resolve a bet (declare winner)
export const resolve = mutation({
  args: {
    betId: v.id("bets"),
    winnerId: v.id("users"),
  },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      throw new Error("Not authenticated");
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      throw new Error("User not found");
    }

    const bet = await ctx.db.get(args.betId);

    if (!bet) {
      throw new Error("Bet not found");
    }

    // Only participants can resolve
    if (
      bet.creatorId !== currentUser._id &&
      bet.opponentId !== currentUser._id
    ) {
      throw new Error("Not authorized to resolve this bet");
    }

    if (bet.status !== "active") {
      throw new Error("Bet is not active");
    }

    // Winner must be one of the participants
    if (args.winnerId !== bet.creatorId && args.winnerId !== bet.opponentId) {
      throw new Error("Winner must be a participant");
    }

    const resolvedAt = Date.now();

    await ctx.db.patch(args.betId, {
      status: "completed",
      winnerId: args.winnerId,
      resolvedAt,
    });

    // Update tally
    const loserId =
      args.winnerId === bet.creatorId ? bet.opponentId : bet.creatorId;

    // Find or create tally
    const existingTally = await ctx.db
      .query("tallies")
      .withIndex("by_users", (q) =>
        q.eq("user1Id", bet.creatorId).eq("user2Id", bet.opponentId)
      )
      .first();

    const reverseTally = await ctx.db
      .query("tallies")
      .withIndex("by_users", (q) =>
        q.eq("user1Id", bet.opponentId).eq("user2Id", bet.creatorId)
      )
      .first();

    const tally = existingTally || reverseTally;

    if (tally) {
      const isWinnerUser1 = args.winnerId === tally.user1Id;

      await ctx.db.patch(tally._id, {
        user1Wins: tally.user1Wins + (isWinnerUser1 ? 1 : 0),
        user2Wins: tally.user2Wins + (isWinnerUser1 ? 0 : 1),
        user1Earnings:
          tally.user1Earnings + (isWinnerUser1 ? bet.amount : -bet.amount),
        user2Earnings:
          tally.user2Earnings + (isWinnerUser1 ? -bet.amount : bet.amount),
        totalBets: tally.totalBets + 1,
      });
    } else {
      // Create new tally if it doesn't exist
      const isWinnerCreator = args.winnerId === bet.creatorId;

      await ctx.db.insert("tallies", {
        user1Id: bet.creatorId,
        user2Id: bet.opponentId,
        user1Wins: isWinnerCreator ? 1 : 0,
        user2Wins: isWinnerCreator ? 0 : 1,
        user1Earnings: isWinnerCreator ? bet.amount : -bet.amount,
        user2Earnings: isWinnerCreator ? -bet.amount : bet.amount,
        totalBets: 1,
      });
    }

    return args.betId;
  },
});

// Cancel a bet
export const cancel = mutation({
  args: { betId: v.id("bets") },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      throw new Error("Not authenticated");
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      throw new Error("User not found");
    }

    const bet = await ctx.db.get(args.betId);

    if (!bet) {
      throw new Error("Bet not found");
    }

    // Only creator can cancel
    if (bet.creatorId !== currentUser._id) {
      throw new Error("Only the creator can cancel this bet");
    }

    if (bet.status === "completed") {
      throw new Error("Cannot cancel a completed bet");
    }

    await ctx.db.patch(args.betId, { status: "cancelled" });

    return args.betId;
  },
});
