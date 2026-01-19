import { v } from "convex/values";
import { mutation, query } from "./_generated/server";
import { Id } from "./_generated/dataModel";

// Get all friends for current user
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

    // Get friendships where current user is either user1 or user2
    const friendships1 = await ctx.db
      .query("friendships")
      .withIndex("by_user1", (q) => q.eq("userId1", currentUser._id))
      .collect();

    const friendships2 = await ctx.db
      .query("friendships")
      .withIndex("by_user2", (q) => q.eq("userId2", currentUser._id))
      .collect();

    const allFriendships = [...friendships1, ...friendships2];

    // Enrich with user data
    const enrichedFriendships = await Promise.all(
      allFriendships.map(async (friendship) => {
        const friendUserId =
          friendship.userId1 === currentUser._id
            ? friendship.userId2
            : friendship.userId1;
        const friendUser = await ctx.db.get(friendUserId);

        return {
          ...friendship,
          friend: friendUser,
          isRequester: friendship.userId1 === currentUser._id,
        };
      })
    );

    return enrichedFriendships;
  },
});

// Get accepted friends only
export const listAccepted = query({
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

    const friendships1 = await ctx.db
      .query("friendships")
      .withIndex("by_user1", (q) => q.eq("userId1", currentUser._id))
      .collect();

    const friendships2 = await ctx.db
      .query("friendships")
      .withIndex("by_user2", (q) => q.eq("userId2", currentUser._id))
      .collect();

    const acceptedFriendships = [...friendships1, ...friendships2].filter(
      (f) => f.status === "accepted"
    );

    const enrichedFriendships = await Promise.all(
      acceptedFriendships.map(async (friendship) => {
        const friendUserId =
          friendship.userId1 === currentUser._id
            ? friendship.userId2
            : friendship.userId1;
        const friendUser = await ctx.db.get(friendUserId);

        return {
          ...friendship,
          friend: friendUser,
        };
      })
    );

    return enrichedFriendships;
  },
});

// Get pending friend requests (received)
export const listPendingReceived = query({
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

    // Pending requests where current user is the recipient (userId2)
    const pendingRequests = await ctx.db
      .query("friendships")
      .withIndex("by_user2", (q) => q.eq("userId2", currentUser._id))
      .collect();

    const pendingOnly = pendingRequests.filter((f) => f.status === "pending");

    const enrichedRequests = await Promise.all(
      pendingOnly.map(async (friendship) => {
        const requester = await ctx.db.get(friendship.userId1);
        return {
          ...friendship,
          requester,
        };
      })
    );

    return enrichedRequests;
  },
});

// Send a friend request
export const sendRequest = mutation({
  args: { toUserId: v.id("users") },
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

    if (currentUser._id === args.toUserId) {
      throw new Error("Cannot send friend request to yourself");
    }

    // Check if friendship already exists
    const existingFriendship = await ctx.db
      .query("friendships")
      .withIndex("by_users", (q) =>
        q.eq("userId1", currentUser._id).eq("userId2", args.toUserId)
      )
      .first();

    const reverseFriendship = await ctx.db
      .query("friendships")
      .withIndex("by_users", (q) =>
        q.eq("userId1", args.toUserId).eq("userId2", currentUser._id)
      )
      .first();

    if (existingFriendship || reverseFriendship) {
      throw new Error("Friendship already exists");
    }

    const friendshipId = await ctx.db.insert("friendships", {
      userId1: currentUser._id,
      userId2: args.toUserId,
      status: "pending",
      createdAt: Date.now(),
    });

    return friendshipId;
  },
});

// Accept a friend request
export const acceptRequest = mutation({
  args: { friendshipId: v.id("friendships") },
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

    const friendship = await ctx.db.get(args.friendshipId);

    if (!friendship) {
      throw new Error("Friendship not found");
    }

    if (friendship.userId2 !== currentUser._id) {
      throw new Error("Not authorized to accept this request");
    }

    if (friendship.status !== "pending") {
      throw new Error("Request is not pending");
    }

    await ctx.db.patch(args.friendshipId, { status: "accepted" });

    // Create initial tally for the new friendship
    await ctx.db.insert("tallies", {
      user1Id: friendship.userId1,
      user2Id: friendship.userId2,
      user1Wins: 0,
      user2Wins: 0,
      user1Earnings: 0,
      user2Earnings: 0,
      totalBets: 0,
    });

    return args.friendshipId;
  },
});

// Decline a friend request
export const declineRequest = mutation({
  args: { friendshipId: v.id("friendships") },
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

    const friendship = await ctx.db.get(args.friendshipId);

    if (!friendship) {
      throw new Error("Friendship not found");
    }

    if (friendship.userId2 !== currentUser._id) {
      throw new Error("Not authorized to decline this request");
    }

    await ctx.db.patch(args.friendshipId, { status: "declined" });

    return args.friendshipId;
  },
});

// Remove a friend
export const remove = mutation({
  args: { friendshipId: v.id("friendships") },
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

    const friendship = await ctx.db.get(args.friendshipId);

    if (!friendship) {
      throw new Error("Friendship not found");
    }

    if (
      friendship.userId1 !== currentUser._id &&
      friendship.userId2 !== currentUser._id
    ) {
      throw new Error("Not authorized to remove this friendship");
    }

    await ctx.db.delete(args.friendshipId);

    return args.friendshipId;
  },
});
