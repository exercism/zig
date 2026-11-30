const std = @import("std");
const mem = std.mem;
const testing = std.testing;

const game_of_life = @import("game_of_life.zig");

fn testTick(comptime T: type) fn (mem.Allocator, []const T, []const T) anyerror!void {
    return struct {
        fn run(allocator: mem.Allocator, expected: []const T, matrix: []const T) anyerror!void {
            const actual = try game_of_life.tick(T, allocator, matrix);
            defer allocator.free(actual);
            try testing.expectEqualSlices(T, expected, actual);
        }
    }.run;
}

test "live cells with zero live neighbors die" {
    const matrix = [_]u3{
        0b000,
        0b010,
        0b000,
    };
    const expected = [_]u3{
        0b000,
        0b000,
        0b000,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u3),
        .{ &expected, &matrix },
    );
}

test "live cells with only one live neighbor die" {
    const matrix = [_]u3{
        0b000,
        0b010,
        0b010,
    };
    const expected = [_]u3{
        0b000,
        0b000,
        0b000,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u3),
        .{ &expected, &matrix },
    );
}

test "live cells with two live neighbors stay alive" {
    const matrix = [_]u3{
        0b101,
        0b101,
        0b101,
    };
    const expected = [_]u3{
        0b000,
        0b101,
        0b000,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u3),
        .{ &expected, &matrix },
    );
}

test "live cells with three live neighbors stay alive" {
    const matrix = [_]u3{
        0b010,
        0b100,
        0b110,
    };
    const expected = [_]u3{
        0b000,
        0b100,
        0b110,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u3),
        .{ &expected, &matrix },
    );
}

test "dead cells with three live neighbors become alive" {
    const matrix = [_]u3{
        0b110,
        0b000,
        0b100,
    };
    const expected = [_]u3{
        0b000,
        0b110,
        0b000,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u3),
        .{ &expected, &matrix },
    );
}

test "live cells with four or more neighbors die" {
    const matrix = [_]u3{
        0b111,
        0b111,
        0b111,
    };
    const expected = [_]u3{
        0b101,
        0b000,
        0b101,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u3),
        .{ &expected, &matrix },
    );
}

test "bigger matrix" {
    const matrix = [_]u8{
        0b11011000,
        0b10110000,
        0b11100111,
        0b00000110,
        0b10001100,
        0b11000111,
        0b00101001,
        0b10000011,
    };
    const expected = [_]u8{
        0b11011000,
        0b00000110,
        0b10111101,
        0b10000001,
        0b11001001,
        0b11010001,
        0b10000000,
        0b00000011,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u8),
        .{ &expected, &matrix },
    );
}

test "matrix with 32 columns" {
    const matrix = [_]u32{
        0b11101100011011101111101101001000,
        0b10111110101100100011100010011000,
        0b11101101000001101011111010110110,
        0b10010001001000000101101010010110,
        0b10010011011100010000110000101100,
    };
    const expected = [_]u32{
        0b10100010011011110100110110011000,
        0b00000001101100001000000010000000,
        0b10000001111101110000001010100010,
        0b10010101011100111100001000000000,
        0b00000011111100000001110000011110,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u32),
        .{ &expected, &matrix },
    );
}

test "matrix with 64 columns" {
    const matrix = [_]u64{
        0b1110000110101001010001010010111110010000011100101101011101111010,
        0b0000001001010001010100001101011111010101001100111111001000101100,
        0b1001110000100000111111011100101100001111101011011100001000010010,
        0b0101010110010100000111000011111101010100100110010011011000010000,
        0b0011110111011101100111110001011111010010011001010000100001111010,
    };
    const expected = [_]u64{
        0b0100000111110000001000001111100001101000010100100001111101101000,
        0b1011111111010001000101000001000001110101000000000001100001000010,
        0b0011010111111000110001110000000001010000101001000000101100110100,
        0b0100000100010111000000000110000001010000100000010111111000000100,
        0b0011010101110110000100100011000001001000011110100001110000111000,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u64),
        .{ &expected, &matrix },
    );
}

test "matrix with 128 columns" {
    const matrix = [_]u128{
        0b10101001001001011001100100100000010011011110101000100101110010011101101010001011101001001100000001001100010111010011110001001010,
        0b01001111101100110001100011010110010011100100000101100000100010100101000100001100101100001000011010010110101000010010000001010011,
        0b10011010101000010100100100001010100111111101011010010001111111010101000001001110100111101110100111101001111101010011001100111101,
        0b00110000010000010110011100010011110010111010000110111010000001000000011101101010000110111111110101010101111001011001110100011010,
        0b00010010001111011010100010110011110101110100111100011111001010100111100000000000010000101000100111001000111010000011011001011101,
    };
    const expected = [_]u128{
        0b01011001111100011001100011100000000010011110000001100001110001011101100100001011101100001100000000001110011110100011100000100111,
        0b11100000101100000010010111111111111000000001100111110010000000100101000110010000101000100010011000010010000001011100011011000001,
        0b01000010101100010100100100111000001100000000001000001001111100001000100101100010010000100000000000000000000110010110011110000001,
        0b00100101010010010010111110111000000000000011000011100000000000001100011011111011001100000000010000010110000001011100000110000001,
        0b00110000001110111011011100110010011011000100011110100011000001000011111000000000000001101010111101101001001100000011011000110110,
    };
    try testing.checkAllAllocationFailures(
        testing.allocator,
        testTick(u128),
        .{ &expected, &matrix },
    );
}
