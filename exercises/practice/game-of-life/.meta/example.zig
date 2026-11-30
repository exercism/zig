const std = @import("std");
const mem = std.mem;

pub fn tick(comptime T: type, allocator: mem.Allocator, matrix: []const T) mem.Allocator.Error![]T {
    const column_count = @bitSizeOf(T);
    comptime std.debug.assert(@typeInfo(T).int.signedness == .unsigned and 1 <= column_count and column_count <= 128);

    const row_count: usize = matrix.len;
    const result = try allocator.alloc(T, row_count);
    for (0..row_count) |i| {
        var above_row: T = if (i == 0) 0 else matrix[i - 1];
        var row: T = matrix[i];
        var below_row: T = if (i + 1 == row_count) 0 else matrix[i + 1];

        var new_row: u128 = 0;

        var right_column: u128 = 0;
        var cell: u128 = 0;
        var column: u128 = 0;
        var left_cell: u128 = row & 1;
        var left_column: u128 = (above_row & 1) + left_cell + (below_row & 1);

        for (0..column_count) |_| {
            above_row = std.math.shr(T, above_row, 1);
            row = std.math.shr(T, row, 1);
            below_row = std.math.shr(T, below_row, 1);

            right_column = column;
            cell = left_cell;
            column = left_column;
            left_cell = row & 1;
            left_column = (above_row & 1) + left_cell + (below_row & 1);

            const alive = ((right_column + column + left_column - cell) | cell) == 3;
            new_row = std.math.rotr(u128, new_row | @intFromBool(alive), 1);
        }

        result[i] = @truncate(std.math.rotl(u128, new_row, column_count));
    }

    return result;
}
