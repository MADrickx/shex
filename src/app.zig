//! Composition root: pass this (or a subset) into the server and handlers.
//! Add DB pools, metrics, etc. as fields — not as a "base class".
// @@why: Zig has no classes/inheritance; “service provider” patterns use structs + explicit init/deinit.

// @@syntax: std.mem.Allocator is the interface for dynamic memory; pass it everywhere you allocate so ownership stays explicit.
const std = @import("std");
const Config = @import("config.zig").Config;
// @@why: The httpz `Server` instance lives inside `server/run` (stack + defer), not on `App`—no `server` field here.

// @@syntax: pub const App = struct { ... } defines a public struct type named App (like a bundle/C# service holder, but value-oriented).
pub const App = struct {
    // @@syntax: Field types are fixed at compile time; allocator and config are stored by value (config may own heap via _host_buf).
    allocator: std.mem.Allocator,
    config: Config,

    // @@logic: init copies config into the App value; caller must not free the same Config twice (single ownership in app).
    pub fn init(allocator: std.mem.Allocator, config: Config) App {
        return .{
            .allocator = allocator,
            .config = config,
        };
    }

    // @@syntax: *App is a mutable pointer; methods on pointers use self: *App.
    // @@logic: Free config first while allocator is still valid; later add pools closed before allocator teardown at caller.
    pub fn deinit(self: *App) void {
        self.config.deinit(self.allocator);
        // Future: pools, clients, etc. after config (reverse order of init).
    }
};

// @@syntax: test "name" { } registers a test; std.testing.allocator is the GPA for leak detection in tests.
test "app init deinit" {
    var app = App.init(std.testing.allocator, Config.initDefault());
    defer app.deinit();
}
