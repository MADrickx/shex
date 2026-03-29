//! Auth HTTP surface (e.g. login, refresh) — stubs until JWT / session layer exists.
const httpz = @import("httpz");
const Router = @import("../../router_types.zig").Router;

pub fn register(router: *Router) void {
    router.post("/api/auth/login", loginNotImplemented, .{});
}

fn loginNotImplemented(_: *httpz.Request, res: *httpz.Response) !void {
    res.status = 501;
    res.content_type = .JSON;
    res.body = "{\"error\":\"not implemented\"}";
}
