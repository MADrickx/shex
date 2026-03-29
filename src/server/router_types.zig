//! Shared httpz router type for `Server(void)` — use this in every `handlers/**/routes.zig` `register` signature.
const httpz = @import("httpz");

/// Router for void handler: actions are `*const fn (*Request, *Response) anyerror!void`.
pub const Router = httpz.Router(void, httpz.Action(void));
