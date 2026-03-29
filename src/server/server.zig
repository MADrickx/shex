//! Bind, accept loop — **[http.zig](https://github.com/karlseguin/http.zig)** (`@import("httpz")`).
//! Wired in [`build.zig`](../../build.zig) / [`build.zig.zon`](../../build.zig.zon).
//!
//! **Listen address:** httpz uses `httpz.Config.address`, a tagged union (`AddressConfig`), not loose host + port fields.
//! Common cases from upstream docs / examples:
//! - `.address = .localhost(5882)` — IPv4 **127.0.0.1** + port (same as `AddressConfig.localhost(port)` in `httpz` `config.zig`).
//! - `.address = .all(port)` — **0.0.0.0** (all interfaces).
//! - `.address = .{ .ip = .{ .host = "10.0.0.1", .port = 8080 } }` — resolve host string + port.
// @@logic: `httpzAddress` maps our env-driven `Config` into that `AddressConfig` shape.

const Config = @import("../config.zig").Config;
const httpz = @import("httpz");
const routes = @import("routes.zig");
const std = @import("std");

/// Maps [`Config`](../config.zig) (`listen_host` + `listen_port`) to httpz’s `AddressConfig`.
// @@syntax: `httpz.Config.AddressConfig` is a `union(enum)` — `.localhost` / `.all` / `.ip` / `.addr` (see upstream `config.zig`).
// @@why: Use `.localhost` / `.all` when strings match so we avoid extra DNS work; otherwise use `.ip` with host slice.
pub fn httpzAddress(cfg: Config) !httpz.Config.AddressConfig {
    const h = cfg.listen_host;
    if (std.mem.eql(u8, h, "127.0.0.1") or std.mem.eql(u8, h, "localhost")) {
        return .localhost(cfg.listen_port);
    }
    if (std.mem.eql(u8, h, "0.0.0.0")) {
        return .all(cfg.listen_port);
    }
    return .{ .ip = .{ .host = h, .port = cfg.listen_port } };
}

/// Starts the HTTP server (blocks on `listen`). Call from `main` after `App` / `Config` are ready.
pub fn run(allocator: std.mem.Allocator, cfg: Config) !void {
    const address = try httpzAddress(cfg);

    var server = try httpz.Server(void).init(allocator, .{
        .address = address,
        .timeout = .{ .request = @truncate(cfg.shutdown_timeout_ms) },
    }, {});
    defer server.deinit();
    defer server.stop();

    const router = try server.router(.{});
    routes.registerAll(router);

    std.log.info("listening http://{s}:{d}/ (see routes.zig)", .{ cfg.listen_host, cfg.listen_port });
    try server.listen();
}
