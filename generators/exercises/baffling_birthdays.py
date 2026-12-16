"""Test generator for baffling-birthdays.

The statistical tests are Pearson chi-squared tests. Every expected count below
is derived from the calendar, and every critical value is quoted from R so that
it can be checked independently.
"""

# Birthdates are generated in groups.
GROUP_SIZE = 25
GROUP_COUNT = 4380
SAMPLE_SIZE = GROUP_SIZE * GROUP_COUNT

FIRST_YEAR = 1901
LAST_YEAR = 2099
MONTH_LENGTHS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]


def is_leap(year):
    return year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)


YEARS = [y for y in range(FIRST_YEAR, LAST_YEAR + 1) if not is_leap(y)]
BIRTHDAYS = [
    (m + 1, d + 1) for m, length in enumerate(MONTH_LENGTHS) for d in range(length)
]

assert len(YEARS) == 150 and len(BIRTHDAYS) == 365
# Each of the 150 * 365 equally likely birthdates is expected exactly twice.
PER_DATE = SAMPLE_SIZE // (len(YEARS) * len(BIRTHDAYS))
assert PER_DATE * len(YEARS) * len(BIRTHDAYS) == SAMPLE_SIZE

# Each of the ten statistical tests rejects a correct solution with probability
# below 1/10000, so that all ten together do so with probability below 1/1000.
ALPHA = "1/10000"

# R: qchisq(1 - 1/10000, df)
CRITICAL_VALUES = {
    11: "37.3669864379973",
    24: "58.612969748302",
    30: "67.6326302574144",
    47: "91.8411828889075",
    149: "221.897439244289",
    364: "472.994710952556",
}

# The probability that 25 people share a birthday is
# R: p <- 1 - prod((365 - 0:24) / 365)            # 0.568699703969464
# and the number of groups with a shared birthday, among 4380, is binomial.
# R: qbinom(1/20000, 4380, p)                     # 2363
# R: qbinom(1 - 1/20000, 4380, p)                 # 2618
SHARED_MIN = 2363
SHARED_MAX = 2618
assert (GROUP_SIZE, GROUP_COUNT) == (25, 4380)

# Tolerances for the estimated probabilities, in percentage points, when a
# solution generates at least 10000 groups. For a group of n people:
# R: p <- 1 - prod((365 - 0:(n - 1)) / 365)
# R: 100 * max(p - qbinom(1/20000, 10000, p) / 10000, qbinom(1 - 1/20000, 10000, p) / 10000 - p)
# This gives 1.265182229 for n = 10, 1.949723432 for n = 23, and 0.135957597 for n = 70,
# which are rounded up. More groups give a more precise estimate.
TOLERANCES = {1: "0", 10: "1.3", 23: "2.0", 70: "0.15"}


def expected_counts(cell, cells):
    """Expected number of sampled birthdates in each cell."""
    counts = [0] * cells
    for index, year in enumerate(YEARS):
        for day_of_year, (month, day) in enumerate(BIRTHDAYS):
            counts[cell(year, index, month, day, day_of_year)] += PER_DATE
    assert sum(counts) == SAMPLE_SIZE
    return counts


# name: (cells, cell function, Zig cell function, description of the cell)
TESTS = {
    "days": (
        31,
        lambda year, index, month, day, day_of_year: day - 1,
        "daysCell",
        "day of the month, 1..31",
    ),
    "months": (
        12,
        lambda year, index, month, day, day_of_year: month - 1,
        "monthsCell",
        "month, 1..12",
    ),
    "birthdays": (
        365,
        lambda year, index, month, day, day_of_year: day_of_year,
        "dayOfYear",
        "day of the year, January 1 to December 31",
    ),
    "years": (
        150,
        lambda year, index, month, day, day_of_year: index,
        "yearIndex",
        "valid year, 1901..2099 without leap years",
    ),
    "remainders": (
        48,
        lambda year, index, month, day, day_of_year: (year % 4 - 1) * 16
        + (month % 4) * 4
        + day % 4,
        "remaindersCell",
        "combination (year % 4, month % 4, day % 4)",
    ),
    "years_and_birthdays": (
        25,
        lambda year, index, month, day, day_of_year: (index % 5) * 5 + day_of_year % 5,
        "yearsAndBirthdaysCell",
        "combination (year index % 5, day of year % 5)",
    ),
}


def table(name):
    cells, cell, _, what = TESTS[name]
    expected = expected_counts(cell, cells)
    df = cells - 1
    if len(set(expected)) == 1:
        values = f"@splat({expected[0]})"
    else:
        # A trailing comma makes `zig fmt` keep the first row's width.
        width = 16 if cells > 16 else cells
        rows = [expected[i : i + width] for i in range(0, cells, width)]
        lines = "".join("    " + " ".join(f"{e}," for e in row) + "\n" for row in rows)
        values = f".{{\n{lines}}}"
    return f"""
/// Expected count of each {what},
/// among {SAMPLE_SIZE} birthdates.
///
/// qchisq(1 - {ALPHA}, df = {df}) = {CRITICAL_VALUES[df]}
const {name}_expected: [{cells}]f64 = {values};
const {name}_critical_value = {CRITICAL_VALUES[df]};
"""


HEADER = (
    f"""\
const Birthdate = baffling_birthdays.Birthdate;
const sharedBirthday = baffling_birthdays.sharedBirthday;
const randomBirthdates = baffling_birthdays.randomBirthdates;
const estimatedProbabilityOfSharedBirthday = baffling_birthdays.estimatedProbabilityOfSharedBirthday;

/// The seed for every random number generator, so that test results are reproducible.
const seed = 0x3641_6646_3149_6e39;

// The statistical tests generate `group_count` groups of `group_size` birthdates.
//
// Each test is a chi-squared test at p < {ALPHA}. Together with the three
// estimated probabilities, which have tolerances at the same level, that makes
// ten tests, so a correct solution has less than one chance in a thousand of
// failing any.
// The critical values are quoted from R.
const group_size = {GROUP_SIZE};
const group_count = {GROUP_COUNT};

const month_lengths = [12]u8{{ {", ".join(map(str, MONTH_LENGTHS))} }};
"""
    + "".join(table(name) for name in TESTS)
    + f"""
// The probability that {GROUP_SIZE} people share a birthday is
// R: p <- 1 - prod((365 - 0:24) / 365)   # 0.568699703969464
// The number of groups with a shared birthday is binomial, with bounds
// R: qbinom(1/20000, {GROUP_COUNT}, p)       # {SHARED_MIN}
// R: qbinom(1 - 1/20000, {GROUP_COUNT}, p)   # {SHARED_MAX}
const shared_min = {SHARED_MIN};
const shared_max = {SHARED_MAX};

// The estimated probabilities are compared with the exact ones, as percentages.
// The tolerances allow for an estimate from at least 10000 random groups.
// For a group of n people:
// R: p <- 1 - prod((365 - 0:(n - 1)) / 365)
// R: 100 * max(p - qbinom(1/20000, 10000, p) / 10000, qbinom(1 - 1/20000, 10000, p) / 10000 - p)
// This gives 1.265182229 for n = 10, 1.949723432 for n = 23, and 0.135957597 for n = 70.

fn isValid(birthdate: Birthdate) bool {{
    return birthdate.year >= {FIRST_YEAR} and birthdate.year <= {LAST_YEAR} and birthdate.year % 4 != 0 and
        birthdate.month >= 1 and birthdate.month <= 12 and
        birthdate.day >= 1 and birthdate.day <= month_lengths[birthdate.month - 1];
}}

/// 0..149, counting the valid years from {FIRST_YEAR}.
fn yearIndex(birthdate: Birthdate) usize {{
    const years: usize = birthdate.year - {FIRST_YEAR};
    return years - years / 4;
}}

/// 0..364
fn dayOfYear(birthdate: Birthdate) usize {{
    var days: usize = birthdate.day - 1;
    for (month_lengths[0 .. birthdate.month - 1]) |length| days += length;
    return days;
}}

fn daysCell(birthdate: Birthdate) usize {{
    return birthdate.day - 1;
}}

fn monthsCell(birthdate: Birthdate) usize {{
    return birthdate.month - 1;
}}

fn remaindersCell(birthdate: Birthdate) usize {{
    return @as(usize, birthdate.year % 4 - 1) * 16 + @as(usize, birthdate.month % 4) * 4 + birthdate.day % 4;
}}

fn yearsAndBirthdaysCell(birthdate: Birthdate) usize {{
    return (yearIndex(birthdate) % 5) * 5 + dayOfYear(birthdate) % 5;
}}

/// Generates the sample, where `cell` assigns each birthdate to one of the cells, and checks that
///     chi-squared = sum((observed - expected)^2 / expected)
/// does not exceed the critical value.
fn testChiSquared(
    comptime cells: usize,
    expected: [cells]f64,
    critical_value: f64,
    cell: *const fn (Birthdate) usize,
) !void {{
    var prng = std.Random.DefaultPrng.init(seed);
    var observed: [cells]f64 = @splat(0);
    for (0..group_count) |_| {{
        var group: [group_size]Birthdate = undefined;
        randomBirthdates(prng.random(), &group);
        for (group) |birthdate| {{
            try testing.expect(isValid(birthdate));
            observed[cell(birthdate)] += 1;
        }}
    }}
    var chi_squared: f64 = 0;
    for (observed, expected) |o, e| {{
        chi_squared += (o - e) * (o - e) / e;
    }}
    if (chi_squared > critical_value) {{
        std.debug.print(
            "chi-squared is {{d:.3}}, which exceeds the critical value {{d:.3}}\\n",
            .{{ chi_squared, critical_value }},
        );
        return error.TestUnexpectedResult;
    }}
}}
"""
)


def describe(case, parent):
    return case["description"]


def order_key(case):
    return [
        "sharedBirthday",
        "randomBirthdates",
        "estimatedProbabilityOfSharedBirthday",
    ].index(case["property"])


def gen_shared_birthday(case):
    lines = []
    for date in case["input"]["birthdates"]:
        year, month, day = (int(part) for part in date.split("-"))
        lines.append(f"    .{{ .year = {year}, .month = {month}, .day = {day} }},\n")
    negation = "" if case["expected"] else "!"
    return (
        "const birthdates = [_]Birthdate{\n"
        + "".join(lines)
        + "};\n"
        + f"try testing.expect({negation}sharedBirthday(&birthdates));\n"
    )


LENGTH = """\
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
"""

VALID = """\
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
"""

SHARED = """\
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
"""

SAME_GENERATOR = """\
var prng = std.Random.DefaultPrng.init(seed);
var other_prng = std.Random.DefaultPrng.init(seed);
var group: [group_size]Birthdate = undefined;
var other_group: [group_size]Birthdate = undefined;
randomBirthdates(prng.random(), &group);
randomBirthdates(other_prng.random(), &other_group);
try testing.expectEqualSlices(Birthdate, &group, &other_group);
"""


def gen_estimate(case):
    group_size = case["input"]["groupSize"]
    tolerance = TOLERANCES[group_size]
    call = f"estimatedProbabilityOfSharedBirthday({group_size}, prng.random())"
    if tolerance == "0":
        check = f"try testing.expectEqual({case['expected']}, actual);\n"
    else:
        check = (
            f"try testing.expectApproxEqAbs({case['expected']}, actual, {tolerance});\n"
        )
    return (
        "var prng = std.Random.DefaultPrng.init(seed);\n"
        + f"const actual = {call};\n"
        + check
    )


def gen_case(case):
    prop = case["property"]
    expected = case["expected"]
    if prop == "sharedBirthday":
        return gen_shared_birthday(case)
    if prop == "estimatedProbabilityOfSharedBirthday":
        return gen_estimate(case)
    if expected == "length == groupsize":
        return LENGTH
    (name,) = expected
    if name == "shared":
        return SHARED
    if name == "same_generator":
        return SAME_GENERATOR
    if expected[name] == {"leapYear": False}:
        return VALID
    cells, _, cell, _ = TESTS[name]
    return f"try testChiSquared({cells}, {name}_expected, {name}_critical_value, {cell});\n"
