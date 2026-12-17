const std = @import("std");

pub const Birthdate = struct {
    year: u16, // 1901..2099, excluding leap years
    month: u8, // 1..12
    day: u8, // 1..31
};

pub fn sharedBirthday(birthdates: []const Birthdate) bool {
    _ = birthdates;
    @compileError("please implement the sharedBirthday function");
}

/// Fills `buffer` with random birthdates.
pub fn randomBirthdates(random: std.Random, buffer: []Birthdate) void {
    _ = random;
    _ = buffer;
    @compileError("please implement the randomBirthdates function");
}

/// Estimates the probability, as a percentage, that at least two people
/// in a group of `group_size` share a birthday.
pub fn estimatedProbabilityOfSharedBirthday(comptime group_size: usize, random: std.Random) f64 {
    _ = group_size;
    _ = random;
    @compileError("please implement the estimatedProbabilityOfSharedBirthday function");
}
