const std = @import("std");
const testing = std.testing;

const baffling_birthdays = @import("baffling_birthdays.zig");
const Birthdate = baffling_birthdays.Birthdate;
const sharedBirthday = baffling_birthdays.sharedBirthday;
const randomBirthdates = baffling_birthdays.randomBirthdates;
const estimatedProbabilityOfSharedBirthday = baffling_birthdays.estimatedProbabilityOfSharedBirthday;

/// The seed for every random number generator, so that test results are reproducible.
const seed = 0x3641_6646_3149_6e39;

// The statistical tests generate `group_count` groups of `group_size` birthdates.
//
// Each test is a chi-squared test at p < 1/10000. Together with the three
// estimated probabilities, which have tolerances at the same level, that makes
// ten tests, so a correct solution has less than one chance in a thousand of
// failing any.
// The critical values are quoted from R.
const group_size = 25;
const group_count = 4380;

const month_lengths = [12]u8{ 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };

/// Expected count of each day of the month, 1..31,
/// among 109500 birthdates.
///
/// qchisq(1 - 1/10000, df = 30) = 67.6326302574144
const days_expected: [31]f64 = .{
    3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600,
    3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3600, 3300, 3300, 2100,
};
const days_critical_value = 67.6326302574144;

/// Expected count of each month, 1..12,
/// among 109500 birthdates.
///
/// qchisq(1 - 1/10000, df = 11) = 37.3669864379973
const months_expected: [12]f64 = .{
    9300, 8400, 9300, 9000, 9300, 9000, 9300, 9300, 9000, 9300, 9000, 9300,
};
const months_critical_value = 37.3669864379973;

/// Expected count of each day of the year, January 1 to December 31,
/// among 109500 birthdates.
///
/// qchisq(1 - 1/10000, df = 364) = 472.994710952556
const birthdays_expected: [365]f64 = @splat(300);
const birthdays_critical_value = 472.994710952556;

/// Expected count of each valid year, 1901..2099 without leap years,
/// among 109500 birthdates.
///
/// qchisq(1 - 1/10000, df = 149) = 221.897439244289
const years_expected: [150]f64 = @splat(730);
const years_critical_value = 221.897439244289;

/// Expected count of each combination (year % 4, month % 4, day % 4),
/// among 109500 birthdates.
///
/// qchisq(1 - 1/10000, df = 47) = 91.8411828889075
const remainders_expected: [48]f64 = .{
    2100, 2400, 2400, 2300, 2100, 2400, 2400, 2300, 2100, 2300, 2300, 2200, 2100, 2400, 2400, 2300,
    2100, 2400, 2400, 2300, 2100, 2400, 2400, 2300, 2100, 2300, 2300, 2200, 2100, 2400, 2400, 2300,
    2100, 2400, 2400, 2300, 2100, 2400, 2400, 2300, 2100, 2300, 2300, 2200, 2100, 2400, 2400, 2300,
};
const remainders_critical_value = 91.8411828889075;

/// Expected count of each combination (year index % 5, day of year % 5),
/// among 109500 birthdates.
///
/// qchisq(1 - 1/10000, df = 24) = 58.612969748302
const years_and_birthdays_expected: [25]f64 = @splat(4380);
const years_and_birthdays_critical_value = 58.612969748302;

// The probability that 25 people share a birthday is
// R: p <- 1 - prod((365 - 0:24) / 365)   # 0.568699703969464
// The number of groups with a shared birthday is binomial, with bounds
// R: qbinom(1/20000, 4380, p)       # 2363
// R: qbinom(1 - 1/20000, 4380, p)   # 2618
const shared_min = 2363;
const shared_max = 2618;

// The estimated probabilities are compared with the exact ones, as percentages.
// The tolerances allow for an estimate from at least 10000 random groups.
// For a group of n people:
// R: p <- 1 - prod((365 - 0:(n - 1)) / 365)
// R: 100 * max(p - qbinom(1/20000, 10000, p) / 10000, qbinom(1 - 1/20000, 10000, p) / 10000 - p)
// This gives 1.265182229 for n = 10, 1.949723432 for n = 23, and 0.135957597 for n = 70.

fn isValid(birthdate: Birthdate) bool {
    return birthdate.year >= 1901 and birthdate.year <= 2099 and birthdate.year % 4 != 0 and
        birthdate.month >= 1 and birthdate.month <= 12 and
        birthdate.day >= 1 and birthdate.day <= month_lengths[birthdate.month - 1];
}

/// 0..149, counting the valid years from 1901.
fn yearIndex(birthdate: Birthdate) usize {
    const years: usize = birthdate.year - 1901;
    return years - years / 4;
}

/// 0..364
fn dayOfYear(birthdate: Birthdate) usize {
    var days: usize = birthdate.day - 1;
    for (month_lengths[0 .. birthdate.month - 1]) |length| days += length;
    return days;
}

fn daysCell(birthdate: Birthdate) usize {
    return birthdate.day - 1;
}

fn monthsCell(birthdate: Birthdate) usize {
    return birthdate.month - 1;
}

fn remaindersCell(birthdate: Birthdate) usize {
    return @as(usize, birthdate.year % 4 - 1) * 16 + @as(usize, birthdate.month % 4) * 4 + birthdate.day % 4;
}

fn yearsAndBirthdaysCell(birthdate: Birthdate) usize {
    return (yearIndex(birthdate) % 5) * 5 + dayOfYear(birthdate) % 5;
}

/// Generates the sample, where `cell` assigns each birthdate to one of the cells, and checks that
///     chi-squared = sum((observed - expected)^2 / expected)
/// does not exceed the critical value.
fn testChiSquared(
    comptime cells: usize,
    expected: [cells]f64,
    critical_value: f64,
    cell: *const fn (Birthdate) usize,
) !void {
    var prng = std.Random.DefaultPrng.init(seed);
    var observed: [cells]f64 = @splat(0);
    for (0..group_count) |_| {
        var group: [group_size]Birthdate = undefined;
        randomBirthdates(prng.random(), &group);
        for (group) |birthdate| {
            try testing.expect(isValid(birthdate));
            observed[cell(birthdate)] += 1;
        }
    }
    var chi_squared: f64 = 0;
    for (observed, expected) |o, e| {
        chi_squared += (o - e) * (o - e) / e;
    }
    if (chi_squared > critical_value) {
        std.debug.print(
            "chi-squared is {d:.3}, which exceeds the critical value {d:.3}\n",
            .{ chi_squared, critical_value },
        );
        return error.TestUnexpectedResult;
    }
}

test "one birthdate" {
    const birthdates = [_]Birthdate{
        .{ .year = 2000, .month = 1, .day = 1 },
    };
    try testing.expect(!sharedBirthday(&birthdates));
}

test "two birthdates with same year, month, and day" {
    const birthdates = [_]Birthdate{
        .{ .year = 2000, .month = 1, .day = 1 },
        .{ .year = 2000, .month = 1, .day = 1 },
    };
    try testing.expect(sharedBirthday(&birthdates));
}

test "two birthdates with same year and month, but different day" {
    const birthdates = [_]Birthdate{
        .{ .year = 2012, .month = 5, .day = 9 },
        .{ .year = 2012, .month = 5, .day = 17 },
    };
    try testing.expect(!sharedBirthday(&birthdates));
}

test "two birthdates with same month and day, but different year" {
    const birthdates = [_]Birthdate{
        .{ .year = 1999, .month = 10, .day = 23 },
        .{ .year = 1988, .month = 10, .day = 23 },
    };
    try testing.expect(sharedBirthday(&birthdates));
}

test "two birthdates with same year, but different month and day" {
    const birthdates = [_]Birthdate{
        .{ .year = 2007, .month = 12, .day = 19 },
        .{ .year = 2007, .month = 4, .day = 27 },
    };
    try testing.expect(!sharedBirthday(&birthdates));
}

test "two birthdates with different year, month, and day" {
    const birthdates = [_]Birthdate{
        .{ .year = 1997, .month = 8, .day = 4 },
        .{ .year = 1963, .month = 11, .day = 23 },
    };
    try testing.expect(!sharedBirthday(&birthdates));
}

test "multiple birthdates without shared birthday" {
    const birthdates = [_]Birthdate{
        .{ .year = 1966, .month = 7, .day = 29 },
        .{ .year = 1977, .month = 2, .day = 12 },
        .{ .year = 2001, .month = 12, .day = 25 },
        .{ .year = 1980, .month = 11, .day = 10 },
    };
    try testing.expect(!sharedBirthday(&birthdates));
}

test "multiple birthdates with one shared birthday" {
    const birthdates = [_]Birthdate{
        .{ .year = 1966, .month = 7, .day = 29 },
        .{ .year = 1977, .month = 2, .day = 12 },
        .{ .year = 2001, .month = 7, .day = 29 },
        .{ .year = 1980, .month = 11, .day = 10 },
    };
    try testing.expect(sharedBirthday(&birthdates));
}

test "multiple birthdates with more than one shared birthday" {
    const birthdates = [_]Birthdate{
        .{ .year = 1966, .month = 7, .day = 29 },
        .{ .year = 1977, .month = 2, .day = 12 },
        .{ .year = 2001, .month = 12, .day = 25 },
        .{ .year = 1980, .month = 7, .day = 29 },
        .{ .year = 2019, .month = 2, .day = 12 },
    };
    try testing.expect(sharedBirthday(&birthdates));
}

test "generate requested number of birthdates" {
    const untouched: Birthdate = .{ .year = 0, .month = 0, .day = 0 };
    var prng = std.Random.DefaultPrng.init(seed);
    var buffer: [group_size + 3]Birthdate = @splat(untouched);
    randomBirthdates(prng.random(), buffer[0..0]);
    for (buffer) |birthdate| {
        try testing.expectEqual(untouched, birthdate);
    }
    randomBirthdates(prng.random(), buffer[0..group_size]);
    for (buffer[0..group_size]) |birthdate| {
        try testing.expect(isValid(birthdate));
    }
    for (buffer[group_size..]) |birthdate| {
        try testing.expectEqual(untouched, birthdate);
    }
}

test "years are not leap years" {
    var prng = std.Random.DefaultPrng.init(seed);
    for (0..group_count) |_| {
        var group: [group_size]Birthdate = undefined;
        randomBirthdates(prng.random(), &group);
        for (group) |birthdate| {
            try testing.expect(birthdate.year >= 1901 and birthdate.year <= 2099);
            try testing.expect(birthdate.year % 4 != 0);
            try testing.expect(birthdate.month >= 1 and birthdate.month <= 12);
            try testing.expect(birthdate.day >= 1 and birthdate.day <= month_lengths[birthdate.month - 1]);
        }
    }
}

test "months are random" {
    try testChiSquared(12, months_expected, months_critical_value, monthsCell);
}

test "days are random" {
    try testChiSquared(31, days_expected, days_critical_value, daysCell);
}

test "birthdays are random" {
    try testChiSquared(365, birthdays_expected, birthdays_critical_value, dayOfYear);
}

test "years are random" {
    try testChiSquared(150, years_expected, years_critical_value, yearIndex);
}

test "years, months and days are independent" {
    try testChiSquared(48, remainders_expected, remainders_critical_value, remaindersCell);
}

test "years and birthdays are independent" {
    try testChiSquared(25, years_and_birthdays_expected, years_and_birthdays_critical_value, yearsAndBirthdaysCell);
}

test "random groups share a birthday as often as expected" {
    var prng = std.Random.DefaultPrng.init(seed);
    var shared: usize = 0;
    for (0..group_count) |_| {
        var group: [group_size]Birthdate = undefined;
        randomBirthdates(prng.random(), &group);
        var seen: [365]bool = @splat(false);
        var expected = false;
        for (group) |birthdate| {
            try testing.expect(isValid(birthdate));
            if (seen[dayOfYear(birthdate)]) expected = true;
            seen[dayOfYear(birthdate)] = true;
        }
        try testing.expectEqual(expected, sharedBirthday(&group));
        if (expected) shared += 1;
    }
    try testing.expect(shared >= shared_min);
    try testing.expect(shared <= shared_max);
}

test "birthdates depend only on the random number generator" {
    var prng = std.Random.DefaultPrng.init(seed);
    var other_prng = std.Random.DefaultPrng.init(seed);
    var group: [group_size]Birthdate = undefined;
    var other_group: [group_size]Birthdate = undefined;
    randomBirthdates(prng.random(), &group);
    randomBirthdates(other_prng.random(), &other_group);
    try testing.expectEqualSlices(Birthdate, &group, &other_group);
}

test "for one person" {
    var prng = std.Random.DefaultPrng.init(seed);
    const actual = estimatedProbabilityOfSharedBirthday(1, prng.random());
    try testing.expectEqual(0.0, actual);
}

test "among ten people" {
    var prng = std.Random.DefaultPrng.init(seed);
    const actual = estimatedProbabilityOfSharedBirthday(10, prng.random());
    try testing.expectApproxEqAbs(11.694818, actual, 1.3);
}

test "among twenty-three people" {
    var prng = std.Random.DefaultPrng.init(seed);
    const actual = estimatedProbabilityOfSharedBirthday(23, prng.random());
    try testing.expectApproxEqAbs(50.729723, actual, 2.0);
}

test "among seventy people" {
    var prng = std.Random.DefaultPrng.init(seed);
    const actual = estimatedProbabilityOfSharedBirthday(70, prng.random());
    try testing.expectApproxEqAbs(99.915958, actual, 0.15);
}
