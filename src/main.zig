// @@syntax: @import pulls another module at compile time. "std" is the Zig standard library; "shex" is this project's library module (see build.zig / root.zig).
const std = @import("std");
const shex = @import("shex");

// @@syntax: pub fn main() !void — entry point. pub = visible to the linker. !void = may return an error union (success = void, or an error).
// @@why: Real programs use a real allocator; tests use std.testing.allocator (see body below).
pub fn main() !void {
    // @@syntax: GeneralPurposeAllocator(.{}) is a debug-friendly heap; .{} is an empty anonymous struct of options (defaults).
    // @@why: std.testing.allocator must never run in main—it is for test blocks only and can mis-optimize or violate expectations in release.
    var gpa_state = std.heap.GeneralPurposeAllocator(.{}){};
    // @@syntax: defer runs when main exits (success or error). deinit returns a leak check flag in debug; we discard with _.
    // @@logic: Tear down GPA after all uses of allocator that came from it.
    defer _ = gpa_state.deinit();
    // @@syntax: allocator is an interface (vtable + context) for allocate/free; same type as std.mem.Allocator.
    const allocator = gpa_state.allocator();

    // @@syntax: try propagates errors from fromEnv to main (main returns !void).
    // @@logic: Build Config from environment vars; may allocate strings inside Config (freed later via App.deinit).
    const config = try shex.Config.fromEnv(allocator);
    // @@syntax: var app — mutable struct. App.init copies config into app by value.
    var app = shex.App.init(allocator, config);
    // @@logic: App.deinit frees Config’s owned buffers and will later free other resources owned by App.
    defer app.deinit();

    // @@logic: httpz listen blocks until stop(); see server.zig for `.address = .localhost(port)` mapping.
    try shex.http_server.run(allocator, app.config);
}
