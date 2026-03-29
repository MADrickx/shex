//! Liveness (/healthz) and readiness (/ready).
// @@logic: Liveness = process up; readiness = dependencies OK (DB etc. later).

const httpz = @import("httpz");
const Router = @import("../router_types.zig").Router;

/// Wire health routes — called from [`routes.zig`](../routes.zig).
pub fn register(router: *Router) void {
    router.get("/healthz", healthzGet, .{});
    router.get("/ready", readyGet, .{});
}

// @@syntax: []const u8 return — stable response body bytes (string literal coerces to slice).
pub fn livenessBody() []const u8 {
    return "ok";
}

pub fn readinessStub() []const u8 {
    return "ok";
}

fn healthzGet(_: *httpz.Request, res: *httpz.Response) !void {
    res.status = 200;
    res.body = livenessBody();
}

fn readyGet(_: *httpz.Request, res: *httpz.Response) !void {
    res.status = 200;
    res.body = readinessStub();
}

test "health bodies" {
    const std = @import("std");
    try std.testing.expectEqualStrings("ok", livenessBody());
    try std.testing.expectEqualStrings("ok", readinessStub());
}
