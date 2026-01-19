import { v } from "convex/values";
import { mutation, query } from "./_generated/server";
import { Doc, Id } from "./_generated/dataModel";

// Get current user by Clerk ID
export const getCurrent = query({
  args: {},
  handler: async (ctx) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      return null;
    }

    const user = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    return user;
  },
});

// Get user by ID
export const getById = query({
  args: { userId: v.id("users") },
  handler: async (ctx, args) => {
    return await ctx.db.get(args.userId);
  },
});

// Get user by username
export const getByUsername = query({
  args: { username: v.string() },
  handler: async (ctx, args) => {
    return await ctx.db
      .query("users")
      .withIndex("by_username", (q) => q.eq("username", args.username.toLowerCase()))
      .first();
  },
});

// Search users by username prefix
export const search = query({
  args: { query: v.string() },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      return [];
    }

    // Get current user to exclude from results
    const currentUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    const searchQuery = args.query.toLowerCase();

    // Get all users and filter by username prefix
    const allUsers = await ctx.db.query("users").collect();

    return allUsers
      .filter(
        (user) =>
          user._id !== currentUser?._id &&
          (user.username.toLowerCase().includes(searchQuery) ||
            user.displayName.toLowerCase().includes(searchQuery))
      )
      .slice(0, 10);
  },
});

// Create a new user
export const create = mutation({
  args: {
    username: v.string(),
    displayName: v.string(),
    avatarColor: v.string(),
  },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      throw new Error("Not authenticated");
    }

    // Check if user already exists
    const existingUser = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (existingUser) {
      throw new Error("User already exists");
    }

    // Check if username is taken
    const usernameExists = await ctx.db
      .query("users")
      .withIndex("by_username", (q) => q.eq("username", args.username.toLowerCase()))
      .first();

    if (usernameExists) {
      throw new Error("Username already taken");
    }

    const userId = await ctx.db.insert("users", {
      clerkId: identity.subject,
      username: args.username.toLowerCase(),
      displayName: args.displayName,
      avatarColor: args.avatarColor,
      createdAt: Date.now(),
    });

    return userId;
  },
});

// Update user profile
export const update = mutation({
  args: {
    displayName: v.optional(v.string()),
    avatarColor: v.optional(v.string()),
  },
  handler: async (ctx, args) => {
    const identity = await ctx.auth.getUserIdentity();
    if (!identity) {
      throw new Error("Not authenticated");
    }

    const user = await ctx.db
      .query("users")
      .withIndex("by_clerk_id", (q) => q.eq("clerkId", identity.subject))
      .first();

    if (!user) {
      throw new Error("User not found");
    }

    const updates: Partial<Doc<"users">> = {};
    if (args.displayName !== undefined) {
      updates.displayName = args.displayName;
    }
    if (args.avatarColor !== undefined) {
      updates.avatarColor = args.avatarColor;
    }

    await ctx.db.patch(user._id, updates);

    return user._id;
  },
});

// Check if username is available
export const checkUsername = query({
  args: { username: v.string() },
  handler: async (ctx, args) => {
    const existingUser = await ctx.db
      .query("users")
      .withIndex("by_username", (q) => q.eq("username", args.username.toLowerCase()))
      .first();

    return !existingUser;
  },
});
