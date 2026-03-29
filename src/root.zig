//! By convention, root.zig is the root source file when making a library.
// @@logic: Only declarations that are `pub` here are visible to code that @import("shex") with this module as root (see build.zig).
// @@why: Splitting lib (root + imports) from exe (main.zig) keeps business logic testable without running a process.

// --- Service skeleton (see architecture.md) ---
// @@syntax: @import("app.zig") is a path relative to this module's root file (same src/ directory for sibling files).
// @@logic: Re-export types so consumers write `shex.App` instead of reaching into internal paths.
// @@why: build.zig sets root_source_file to root.zig; anything not pub-re-exported stays private to the shex module graph.
pub const App = @import("app.zig").App;
pub const Config = @import("config.zig").Config;
pub const domain = @import("domain/types.zig");
pub const user = @import("domain/user.zig");
pub const http_server = @import("server/server.zig");
pub const http_router = @import("server/router.zig");
pub const http_middleware = @import("server/middleware.zig");
pub const health_handler = @import("server/handlers/health.zig");
