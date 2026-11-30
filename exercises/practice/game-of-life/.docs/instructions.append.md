# Instructions append

## Input/Output format

Each row of the grid is represented as an unsigned integer.
The comptime parameter `T` is the row type: the number of bits in `T` is the number of columns.

For example, a grid with 3 columns uses `u3`, so

```text
    0 1 0
    1 0 0
    1 1 0
```

is represented as

```zig
const matrix = [_]u3{
    0b010,
    0b100,
    0b110,
};
```

The grid has between 1 and 128 columns, so `T` ranges from `u1` to `u128`.

Use the supplied allocator to allocate the next generation.
The caller owns the returned slice and will free it.
