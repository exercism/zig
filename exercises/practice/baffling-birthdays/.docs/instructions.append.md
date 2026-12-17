# Instructions append

## Birthdates

The provided `Birthdate` struct has `year`, `month` and `day` fields.

`randomBirthdates` fills a buffer with random birthdates, using the given [`std.Random`][random].
Each birthdate should be independently chosen from January 1, 1901 to December 31, 2099, excluding leap years.

Every day should be equally likely.

## Checking randomness

The random birthdates are checked for validity, and their distribution is checked with [chi-squared tests][chi-squared-test].

[random]: https://ziglang.org/documentation/0.17.0/std/#std.Random
[chi-squared-test]: https://en.wikipedia.org/wiki/Pearson%27s_chi-squared_test
