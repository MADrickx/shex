//! Domain types and use-cases: keep this layer free of `std.http` and sockets.
//! Handlers call into here; map `error` → HTTP status at the server edge only.
// @@why: Separating domain from HTTP makes unit tests cheap and rules reusable across transports.

// @@syntax: pub fn name() []const u8 — no ! means infallible function; returns a slice pointing at string literal in .rodata.
pub fn placeholderMessage() []const u8 {
    return "domain";
}

test "domain placeholder" {
    // @@syntax: @import inside test is fine; try propagates test failures from expectEqualStrings.
    try @import("std").testing.expectEqualStrings("domain", placeholderMessage());
}
