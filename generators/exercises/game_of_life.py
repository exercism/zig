USE_MEM = True

HEADER = """
fn testTick(comptime T: type) fn (mem.Allocator, []const T, []const T) anyerror!void {
    return struct {
        fn run(allocator: mem.Allocator, expected: []const T, matrix: []const T) anyerror!void {
            const actual = try game_of_life.tick(T, allocator, matrix);
            defer allocator.free(actual);
            try testing.expectEqualSlices(T, expected, actual);
        }
    }.run;
}
"""


def encode(row):
    """A row of 0/1 cells as a binary literal, one digit per column (leftmost column first)."""
    return "0b" + "".join(map(str, row))


def rows_literal(row_type, matrix):
    return f"[_]{row_type}{{\n" + "".join(f"    {encode(row)},\n" for row in matrix) + "}"


def gen_case(case):
    matrix = case["input"]["matrix"]
    row_type = f"u{len(matrix[0])}"
    return (
        f"    const matrix = {rows_literal(row_type, matrix)};\n"
        f"    const expected = {rows_literal(row_type, case['expected'])};\n"
        "    try testing.checkAllAllocationFailures(\n"
        "        testing.allocator,\n"
        f"        testTick({row_type}),\n"
        "        .{ &expected, &matrix },\n"
        "    );\n"
    )
