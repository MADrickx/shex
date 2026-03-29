//! User HTTP surface — extend with real DB-backed handlers later.
const httpz = @import("httpz");
const Router = @import("../../router_types.zig").Router;

pub fn register(router: *Router) void {
    router.get("/api/users", listUsers, .{});
}

fn listUsers(_: *httpz.Request, res: *httpz.Response) !void {
    res.status = 200;
    res.content_type = .JSON;
    res.body = "[]";
}
