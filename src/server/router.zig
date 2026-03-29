//! **Routing** is centralized in [`routes.zig`](routes.zig): domain modules under `handlers/<name>/` expose `register(router)`.
// @@why: Explicit registration stays grep-friendly; folder layout still mirrors API areas.

pub fn placeholderDispatch() void {}
