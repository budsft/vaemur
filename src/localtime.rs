//! Wall-clock times of day in the local time zone, for timers that end at
//! one.

/// Minutes in a day: a time of day is a minute from 0 to one less.
pub const DAY_MINUTES: u32 = 24 * 60;

/// The next time the local clock shows `minute` (of the day) after `now`,
/// both as ms since the epoch. Worked out by the C library, so days with a
/// daylight saving change come out right.
pub fn next_time_of_day(minute: u32, now: i64) -> i64 {
    let secs = now.div_euclid(1000) as libc::time_t;
    // SAFETY: plain C calls on values owned here; a zeroed tm is valid.
    let mut today: libc::tm = unsafe { std::mem::zeroed() };
    if unsafe { libc::localtime_r(&secs, &mut today) }.is_null() {
        return now + 60_000;
    }
    for day in 0..=2 {
        let mut tm = today;
        tm.tm_mday += day;
        tm.tm_hour = (minute % DAY_MINUTES / 60) as libc::c_int;
        tm.tm_min = (minute % 60) as libc::c_int;
        tm.tm_sec = 0;
        tm.tm_isdst = -1; // worked out for that day
        let at = unsafe { libc::mktime(&mut tm) } as i64 * 1000;
        if at > now {
            return at;
        }
    }
    now + 60_000
}

/// The minute of the day the local clock shows at `at`.
#[cfg(test)]
pub fn minute_of_day(at: i64) -> u32 {
    let secs = at.div_euclid(1000) as libc::time_t;
    let mut tm: libc::tm = unsafe { std::mem::zeroed() };
    unsafe { libc::localtime_r(&secs, &mut tm) };
    (tm.tm_hour * 60 + tm.tm_min) as u32
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_next_time_is_within_a_day_and_on_the_minute() {
        let start = 1_797_000_000_000; // December 2026
        for step in 0..500 {
            let now = start + step * 47 * 60_000 + 12_345;
            for minute in [0, 1, 450, 1050, 1439] {
                let at = next_time_of_day(minute, now);
                assert!(at > now && at - now <= 25 * 3_600_000, "{minute} after {now}: {at}");
                assert_eq!(at % 60_000, 0);
            }
            // Away from the hours a clock change can skip.
            assert_eq!(minute_of_day(next_time_of_day(1050, now)), 1050);
        }
    }

    #[test]
    fn a_time_showing_now_means_tomorrow() {
        let at = next_time_of_day(1050, 1_797_000_000_000);
        assert_eq!(next_time_of_day(1050, at - 1), at);
        let next = next_time_of_day(1050, at);
        assert!((23 * 3_600_000..=25 * 3_600_000).contains(&(next - at)));
        assert_eq!(next_time_of_day(1050, at + 20_000), next);
    }
}
