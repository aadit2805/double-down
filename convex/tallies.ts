import { v } from "convex/values";
import { query } from "./_generated/server";

// Get all tallies for current user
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

    // Get all tallies
    const allTallies = await ctx.db.query("tallies").collect();

    // Filter to only include tallies where current user is involved
    const userTallies = allTallies.filter(
      (tally) =>
        tally.user1Id === currentUser._id || tally.user2Id === currentUser._id
    );

    // Enrich with user data
    const enrichedTallies = await Promise.all(
      userTallies.map(async (tally) => {
        const user1 = await ctx.db.get(tally.user1Id);
        const user2 = await ctx.db.get(tally.user2Id);

        const friendId =
          tally.user1Id === currentUser._id ? tally.user2Id : tally.user1Id;
        const friend =
          tally.user1Id === currentUser._id ? user2 : user1;

        const myWins =
          tally.user1Id === currentUser._id ? tally.user1Wins : tally.user2Wins;
        const theirWins =
          tally.user1Id === currentUser._id ? tally.user2Wins : tally.user1Wins;
        const myEarnings =
          tally.user1Id === currentUser._id
            ? tally.user1Earnings
            : tally.user2Earnings;

        return {
          ...tally,
          user1,
          user2,
          friend,
          friendId,
          myWins,
          theirWins,
          myEarnings,
        };
      })
    );

    return enrichedTallies;
  },
});

// Get tally with a specific friend
export const getWithFriend = query({
  args: { friendId: v.id("users") },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      return null;
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      return null;
    }

    // Try both orderings
    const tally1 = await ctx.db
      .query("tallies")
      .withIndex("by_users", (q) =>
        q.eq("user1Id", currentUser._id).eq("user2Id", args.friendId)
      )
      .first();

    const tally2 = await ctx.db
      .query("tallies")
      .withIndex("by_users", (q) =>
        q.eq("user1Id", args.friendId).eq("user2Id", currentUser._id)
      )
      .first();

    const tally = tally1 || tally2;

    if (!tally) {
      return null;
    }

    const friend = await ctx.db.get(args.friendId);

    const myWins =
      tally.user1Id === currentUser._id ? tally.user1Wins : tally.user2Wins;
    const theirWins =
      tally.user1Id === currentUser._id ? tally.user2Wins : tally.user1Wins;
    const myEarnings =
      tally.user1Id === currentUser._id
        ? tally.user1Earnings
        : tally.user2Earnings;

    return {
      ...tally,
      friend,
      myWins,
      theirWins,
      myEarnings,
    };
  },
});

// Get aggregated stats for current user
export const getStats = query({
  args: {},
  handler: async (ctx) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      return { totalWins: 0, totalLosses: 0, totalEarnings: 0, totalBets: 0 };
    }

    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!currentUser) {
      return { totalWins: 0, totalLosses: 0, totalEarnings: 0, totalBets: 0 };
    }

    const allTallies = await ctx.db.query("tallies").collect();

    const userTallies = allTallies.filter(
      (tally) =>
        tally.user1Id === currentUser._id || tally.user2Id === currentUser._id
    );

    let totalWins = 0;
    let totalLosses = 0;
    let totalEarnings = 0;
    let totalBets = 0;

    for (const tally of userTallies) {
      if (tally.user1Id === currentUser._id) {
        totalWins += tally.user1Wins;
        totalLosses += tally.user2Wins;
        totalEarnings += tally.user1Earnings;
      } else {
        totalWins += tally.user2Wins;
        totalLosses += tally.user1Wins;
        totalEarnings += tally.user2Earnings;
      }
      totalBets += tally.totalBets;
    }

    return { totalWins, totalLosses, totalEarnings, totalBets };
  },
});

// Get leaderboard (friends ranked by earnings against current user)
export const getLeaderboard = query({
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

    const allTallies = await ctx.db.query("tallies").collect();

    const userTallies = allTallies.filter(
      (tally) =>
        tally.user1Id === currentUser._id || tally.user2Id === currentUser._id
    );

    const leaderboard = await Promise.all(
      userTallies.map(async (tally) => {
        const friendId =
          tally.user1Id === currentUser._id ? tally.user2Id : tally.user1Id;
        const friend = await ctx.db.get(friendId);

        // Earnings are from friend's perspective (how much they've won from current user)
        const friendEarnings =
          tally.user1Id === currentUser._id
            ? tally.user2Earnings
            : tally.user1Earnings;

        return {
          friend,
          earnings: friendEarnings,
          totalBets: tally.totalBets,
        };
      })
    );

    // Sort by earnings (highest first)
    return leaderboard.sort((a, b) => b.earnings - a.earnings);
  },
});
