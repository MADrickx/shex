//! Central route registration: one call from [`server.zig`](server.zig) wires every domain module.
//! Each domain owns `handlers/<name>/routes.zig` with `pub fn register(router: *Router) void`.

const Router = @import("router_types.zig").Router;

const auth = @import("handlers/auth/routes.zig");
const health = @import("handlers/health.zig");
const users = @import("handlers/users/routes.zig");

/// Register all HTTP routes (explicit — no filesystem magic).
pub fn registerAll(router: *Router) void {
    health.register(router);
    users.register(router);
    auth.register(router);
}
