//! User model + password handling for persistence (e.g. SQL `users` table).
//!
//! **Passwords:** store only a **one-way hash** (here: **Argon2id** in PHC string form). Never store plaintext;
//! do not “encrypt” passwords for login—**hashing** (slow KDF) is the right primitive.
//! The `password_hash_phc` field maps cleanly to a `TEXT` / `VARCHAR` column.

const std = @import("std");
const argon2 = std.crypto.argon2;

/// Stable row id from the database (e.g. `SERIAL` / `BIGINT PRIMARY KEY`).
pub const UserId = u64;

/// In-memory user row for repositories and handlers.
///
/// **Ownership:** If built with [`registerNew`], call [`deinit`]. Rows deserialized from DB should use
/// allocator-owned slices or a separate “view” type depending on your DB layer.
pub const User = struct {
    id: ?UserId,
    /// Normalized email (e.g. lowercased ASCII trim). DB: unique index recommended.
    email: []const u8,
    /// Argon2 PHC encoding — store as a single string column; includes salt and parameters.
    password_hash_phc: []const u8,

    pub fn deinit(self: *User, allocator: std.mem.Allocator) void {
        allocator.free(self.email);
        allocator.free(self.password_hash_phc);
        self.* = undefined;
    }
};

/// Policy errors from [`validatePasswordPolicy`].
pub const PasswordPolicyError = error{PasswordTooShort};

/// Argon2 parameters: OWASP-recommended **Argon2id** for production services.
/// Tests use lighter parameters so `zig build test` stays fast.
const hash_params: argon2.Params = if (builtin_is_test)
    .{ .t = 3, .m = 32, .p = 4 }
else
    argon2.Params.owasp_2id;

// Zig sets this while compiling `test` blocks / test binaries.
const builtin_is_test = @import("builtin").is_test;

/// Minimum UTF-8 bytes for a password (tune for your product).
pub const min_password_len: usize = 8;

/// Normalize email for storage/compare: trim ASCII spaces, lowercase ASCII letters.
/// Caller owns returned memory (free with `allocator.free`).
pub fn normalizeEmail(allocator: std.mem.Allocator, raw: []const u8) ![]u8 {
    const trimmed = std.mem.trim(u8, raw, &std.ascii.whitespace);
    if (trimmed.len == 0) return error.InvalidEmail;
    const out = try allocator.alloc(u8, trimmed.len);
    for (trimmed, 0..) |c, i| {
        out[i] = if (c >= 'A' and c <= 'Z') c + 32 else c;
    }
    return out;
}

pub const EmailError = error{InvalidEmail};

/// Reject trivially weak passwords before hashing.
pub fn validatePasswordPolicy(password: []const u8) PasswordPolicyError!void {
    if (password.len < min_password_len) return error.PasswordTooShort;
}

/// Hash `plaintext` for database storage. Returns **allocator-owned** PHC string.
pub fn hashPassword(allocator: std.mem.Allocator, plaintext: []const u8) ![]u8 {
    try validatePasswordPolicy(plaintext);
    var stack_buf: [512]u8 = undefined;
    const phc_slice = try argon2.strHash(plaintext, .{
        .allocator = allocator,
        .params = hash_params,
        .mode = .argon2id,
    }, &stack_buf);
    return try allocator.dupe(u8, phc_slice);
}

/// Verify `plaintext` against a stored PHC string (e.g. column read from DB).
pub fn verifyPassword(allocator: std.mem.Allocator, password_hash_phc: []const u8, plaintext: []const u8) !void {
    argon2.strVerify(password_hash_phc, plaintext, .{ .allocator = allocator }) catch |err| switch (err) {
        error.PasswordVerificationFailed => return error.InvalidCredentials,
        else => |e| return e,
    };
}

/// Build a new user: normalized email + Argon2 hash. **`User.deinit`** frees both strings.
pub fn registerNew(allocator: std.mem.Allocator, email_raw: []const u8, password_plain: []const u8) !User {
    const email = try normalizeEmail(allocator, email_raw);
    errdefer allocator.free(email);
    const hash = try hashPassword(allocator, password_plain);
    errdefer allocator.free(hash);
    return .{
        .id = null,
        .email = email,
        .password_hash_phc = hash,
    };
}

test "normalizeEmail" {
    const a = std.testing.allocator;
    const e = try normalizeEmail(a, "  User@Example.COM ");
    defer a.free(e);
    try std.testing.expectEqualStrings("user@example.com", e);
}

test "hash then verify password" {
    const a = std.testing.allocator;
    const pw = "correct horse battery staple";
    const hash = try hashPassword(a, pw);
    defer a.free(hash);
    try verifyPassword(a, hash, pw);
    try std.testing.expectError(error.InvalidCredentials, verifyPassword(a, hash, "wrong"));
}

test "registerNew roundtrip" {
    const a = std.testing.allocator;
    var user = try registerNew(a, "alice@Example.org", "longsecret");
    defer user.deinit(a);
    try std.testing.expectEqual(@as(?UserId, null), user.id);
    try verifyPassword(a, user.password_hash_phc, "longsecret");
}

test "password too short" {
    try std.testing.expectError(error.PasswordTooShort, hashPassword(std.testing.allocator, "short"));
}
