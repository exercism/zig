const std = @import("std");

pub const Birthdate = struct {
    year: u16, // 1901..2099, excluding leap years
    month: u8, // 1..12
    day: u8, // 1..31
};

pub fn sharedBirthday(birthdates: []const Birthdate) bool {
    for (1..birthdates.len) |j| {
        for (0..j) |i| {
            if (birthdates[i].month == birthdates[j].month and birthdates[i].day == birthdates[j].day) {
                return true;
            }
        }
    }
    return false;
}

/// Fills `buffer` with random birthdates.
pub fn randomBirthdates(random: std.Random, buffer: []Birthdate) void {
    const month_lengths = [12]u8{ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };

    for (0..buffer.len) |i| {
        while (true) {
            buffer[i].year = random.intRangeAtMost(u16, 1901, 2099);
            buffer[i].month = random.intRangeAtMost(u8, 1, 12);
            buffer[i].day = random.intRangeAtMost(u8, 1, 31);
            if (buffer[i].year % 4 != 0 and buffer[i].day <= month_lengths[buffer[i].month - 1]) {
                // valid Birthdate
                break;
            }
        }
    }
}

/// Estimates the probability, as a percentage, that at least two people
/// in a group of `group_size` share a birthday.
pub fn estimatedProbabilityOfSharedBirthday(comptime group_size: usize, random: std.Random) f64 {
    const samples = 13001;
    var birthdates: [group_size]Birthdate = undefined;
    var tally: usize = 0;

    for (0..samples) |_| {
        randomBirthdates(random, &birthdates);
        if (sharedBirthday(&birthdates)) {
            tally += 1;
        }
    }

    return @as(f64, @floatFromInt(tally)) * 100.0 / samples;
}
