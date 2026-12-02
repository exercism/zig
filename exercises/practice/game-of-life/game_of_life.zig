const std = @import("std");
const mem = std.mem;

pub fn tick(comptime T: type, allocator: mem.Allocator, matrix: []const T) mem.Allocator.Error![]T {
    _ = allocator;
    _ = matrix;
    @compileError("please implement the tick function");
}
