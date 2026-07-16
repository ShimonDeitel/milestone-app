import Foundation

/// Pure, deterministic age + milestone math. No UI, no I/O — fully unit-tested.
/// All functions take an explicit `calendar` and `now` so tests are reproducible.
enum AgeMath {

    /// A precise breakdown of an elapsed duration into calendar components.
    struct AgeBreakdown: Equatable {
        var years: Int
        var months: Int
        var days: Int
        var hours: Int
        var minutes: Int
        var seconds: Int
    }

    /// Calendar-correct age from `birth` to `now` (handles leap years and varying month lengths).
    /// If `birth` is in the future, every component is clamped to 0.
    static func breakdown(from birth: Date, to now: Date,
                          calendar: Calendar = .current) -> AgeBreakdown {
        guard now > birth else {
            return AgeBreakdown(years: 0, months: 0, days: 0, hours: 0, minutes: 0, seconds: 0)
        }
        let comps = calendar.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: birth, to: now)
        return AgeBreakdown(
            years: comps.year ?? 0,
            months: comps.month ?? 0,
            days: comps.day ?? 0,
            hours: comps.hour ?? 0,
            minutes: comps.minute ?? 0,
            seconds: comps.second ?? 0)
    }

    /// Total whole days lived between two dates (never negative).
    static func totalDays(from birth: Date, to now: Date,
                          calendar: Calendar = .current) -> Int {
        guard now > birth else { return 0 }
        let b = calendar.startOfDay(for: birth)
        let n = calendar.startOfDay(for: now)
        return calendar.dateComponents([.day], from: b, to: n).day ?? 0
    }

    /// Whole years of age (the number most people mean by "how old am I").
    static func ageInYears(from birth: Date, to now: Date,
                           calendar: Calendar = .current) -> Int {
        guard now > birth else { return 0 }
        return calendar.dateComponents([.year], from: birth, to: now).year ?? 0
    }

    /// The next time this date's month+day recurs at/after `now` (the next anniversary/birthday).
    /// For Feb 29 birthdays in a non-leap year, the system calendar rolls to the next valid day.
    static func nextAnniversary(of date: Date, after now: Date,
                                calendar: Calendar = .current) -> Date? {
        let md = calendar.dateComponents([.month, .day], from: date)
        // Search the current year first, then forward, so an anniversary later *today* still counts.
        let startOfToday = calendar.startOfDay(for: now)
        for yearOffset in 0...2 {
            var target = DateComponents()
            target.year = (calendar.component(.year, from: now)) + yearOffset
            target.month = md.month
            target.day = md.day
            if let candidate = calendar.date(from: target),
               calendar.startOfDay(for: candidate) >= startOfToday {
                return candidate
            }
        }
        return nil
    }

    /// Whole days until the next anniversary of `date` (0 means it's today).
    static func daysUntilNextAnniversary(of date: Date, from now: Date,
                                         calendar: Calendar = .current) -> Int? {
        guard let next = nextAnniversary(of: date, after: now, calendar: calendar) else { return nil }
        return totalDays(from: now, to: next, calendar: calendar)
    }

    /// Which numbered anniversary the *next* one will be (e.g. turning 30, or a 5th work anniversary).
    static func upcomingAnniversaryNumber(of date: Date, from now: Date,
                                          calendar: Calendar = .current) -> Int? {
        guard let next = nextAnniversary(of: date, after: now, calendar: calendar) else { return nil }
        let years = calendar.dateComponents([.year], from: date, to: next).year ?? 0
        return max(years, 0)
    }

    /// Projected date when the person reaches a given whole-year age (e.g. their 100th birthday).
    static func dateReachingAge(_ age: Int, birth: Date,
                                calendar: Calendar = .current) -> Date? {
        guard age >= 0 else { return nil }
        return calendar.date(byAdding: .year, value: age, to: birth)
    }

    /// The signed difference, in whole days, between two birthdates (positive => `a` is older).
    /// Used by the Compare screen.
    static func ageGapInDays(_ a: Date, _ b: Date,
                             calendar: Calendar = .current) -> Int {
        let da = calendar.startOfDay(for: a)
        let db = calendar.startOfDay(for: b)
        return abs(calendar.dateComponents([.day], from: da, to: db).day ?? 0)
    }

    /// Human gap between two birthdates as a calendar breakdown (older minus younger).
    static func ageGapBreakdown(_ a: Date, _ b: Date,
                                calendar: Calendar = .current) -> AgeBreakdown {
        let older = min(a, b)
        let younger = max(a, b)
        let comps = calendar.dateComponents([.year, .month, .day], from: older, to: younger)
        return AgeBreakdown(years: comps.year ?? 0, months: comps.month ?? 0,
                            days: comps.day ?? 0, hours: 0, minutes: 0, seconds: 0)
    }
}

extension AgeMath.AgeBreakdown {
    /// Compact "32y 4m 12d" style string (omits leading zero components).
    var shortString: String {
        var parts: [String] = []
        if years > 0 { parts.append("\(years)y") }
        if months > 0 { parts.append("\(months)m") }
        if days > 0 || parts.isEmpty { parts.append("\(days)d") }
        return parts.joined(separator: " ")
    }
}
