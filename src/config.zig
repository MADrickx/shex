//! Environment-backed settings (see guide.md Phase 2).
//!
//! `initDefault` uses only string literals for `listen_host` (nothing to free).
//! `fromEnv` may allocate `listen_host`; always free via `deinit(allocator)`.
//!
//! Where to set `SHEX_*` (Zig reads the **process environment** only—it does not load `.env` files):
//! - **Shell (one run):** e.g. PowerShell `$env:SHEX_LISTEN_PORT="9000"; zig build run`
//! - **Machine / user (persistent):** Windows “Environment variables”, `setx`, or Linux/macOS shell profile / systemd
//! - **Docker / Compose:** `environment:` or `env_file:` (point at a file you create locally; see [.env.example](.env.example))
//! - **IDE:** run/debug configuration “Environment”

// @@syntax: std holds process, fmt, mem, etc.; all compile-time imports.
const std = @import("std");

// @@syntax: pub const Config = struct — public configuration aggregate (like a readonly options object, but we mutate for deinit bookkeeping).
pub const Config = struct {
    /// Listen address; if loaded with `fromEnv`, may point at owned memory (see `_host_buf`).
    // @@syntax: []const u8 is a slice of immutable bytes (UTF-8 text view in conventions).
    listen_host: []const u8,
    /// Shutdown timeout in milliseconds.
    // @@syntax: u32 is unsigned 32-bit; timeouts fit here.
    shutdown_timeout_ms: u32 = 10_000,
    // @@syntax: u16 is unsigned 16-bit; port numbers fit here.
    listen_port: u16,
    /// When non-null, same slice as `listen_host` and must be freed with `allocator`.
    // @@syntax: ?[]u8 is optional owned slice; null means listen_host is a literal, do not free.
    // @@why: Env strings must be copied or owned; literals in initDefault must never be passed to allocator.free.
    _host_buf: ?[]u8 = null,

    // @@logic: All fields get defaults from struct literals; _host_buf null means no heap for host.
    pub fn initDefault() Config {
        return .{
            .listen_host = "127.0.0.1",
            .listen_port = 4200,
            ._host_buf = null,
        };
    }

    /// Reads `SHEX_LISTEN_HOST` and `SHEX_LISTEN_PORT`. Missing vars use defaults.
    /// `SHEX_LISTEN_PORT` must be a decimal integer in range of `u16`.
    // @@syntax: `!Config` on a function = return type is an error union (`Config` or an error); error set is inferred from `return` statements.
    pub fn fromEnv(allocator: std.mem.Allocator) !Config {
        // @@syntax: getEnvVarOwned returns ![]u8 — allocated copy of env value or error. catch |err| switch handles errors.
        // @@logic: Missing var → duplicate default host string (owned); other errors bubble out.
        // @@why: Owned string unifies “from env” and “default dup” both need free in deinit.
        const host_buf = std.process.getEnvVarOwned(allocator, "SHEX_LISTEN_HOST") catch |err| switch (err) {
            error.EnvironmentVariableNotFound => try allocator.dupe(u8, "127.0.0.1"),
            else => return err,
        };
        // @@syntax: errdefer runs only if the function errors after this point; frees partial work on failure.
        errdefer allocator.free(host_buf);

        // @@syntax: blk: label { ... break :blk value; } is a labeled block expression producing a value.
        const port: u16 = blk: {
            const port_str = std.process.getEnvVarOwned(allocator, "SHEX_LISTEN_PORT") catch |err| switch (err) {
                error.EnvironmentVariableNotFound => break :blk 4200,
                else => return err,
            };
            // @@syntax: defer runs at end of blk scope (after parse); frees port_str whether parse succeeds or not.
            defer allocator.free(port_str);
            // @@syntax: parseInt(u16, slice, radix 10) returns !u16; catch return error.InvalidListenPort maps parse failure to one error.
            break :blk std.fmt.parseInt(u16, port_str, 10) catch return error.InvalidListenPort;
        };

        // @@syntax: return .{ ... } returns anonymous struct literal typed as Config (inferred from return type).
        return .{
            .listen_host = host_buf,
            .listen_port = port,
            ._host_buf = host_buf,
        };
    }

    // @@syntax: *Config — pointer so deinit can clear fields (mutation).
    pub fn deinit(self: *Config, allocator: std.mem.Allocator) void {
        // @@syntax: if (optional) |payload| { } unwraps optional; if non-null, buf is []u8 to free.
        if (self._host_buf) |buf| {
            allocator.free(buf);
            self._host_buf = null;
            // @@logic: Clear slice so accidental use after free is easier to spot in debug.
            self.listen_host = "";
        }
    }
};

test "config defaults" {
    const c = Config.initDefault();
    try std.testing.expectEqualStrings("127.0.0.1", c.listen_host);
    try std.testing.expectEqual(@as(u16, 4200), c.listen_port);
}

test "fromEnv defaults when env vars missing" {
    const allocator = std.testing.allocator;
    var c = try Config.fromEnv(allocator);
    defer c.deinit(allocator);
    try std.testing.expectEqual(@as(u16, 4200), c.listen_port);
    try std.testing.expectEqualStrings("127.0.0.1", c.listen_host);
}
