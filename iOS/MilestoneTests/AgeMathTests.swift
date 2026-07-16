import XCTest
@testable import Milestone

/// Pure-logic tests for the age + anniversary + comparison math.
/// Uses a fixed Gregorian calendar in a fixed timezone so results are deterministic.
final class AgeMathTests: XCTestCase {

    private var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0, _ s: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min, second: s))!
    }

    func testBreakdownExactComponents() {
        let birth = date(1990, 1, 1, 0, 0, 0)
        let now = date(2020, 3, 15, 5, 30, 20)
        let b = AgeMath.breakdown(from: birth, to: now, calendar: cal)
        XCTAssertEqual(b.years, 30)
        XCTAssertEqual(b.months, 2)
        XCTAssertEqual(b.days, 14)
        XCTAssertEqual(b.hours, 5)
        XCTAssertEqual(b.minutes, 30)
        XCTAssertEqual(b.seconds, 20)
    }

    func testBreakdownFutureBirthClampsToZero() {
        let birth = date(2050, 1, 1)
        let now = date(2020, 1, 1)
        let b = AgeMath.breakdown(from: birth, to: now, calendar: cal)
        XCTAssertEqual(b, AgeMath.AgeBreakdown(years: 0, months: 0, days: 0, hours: 0, minutes: 0, seconds: 0))
    }

    func testTotalDaysAndAgeInYearsHandleLeapYears() {
        // 2000 and 2004 are leap years; span 2000-01-01 -> 2004-01-01 is 1461 days (3*365 + 366).
        let birth = date(2000, 1, 1)
        let now = date(2004, 1, 1)
        XCTAssertEqual(AgeMath.totalDays(from: birth, to: now, calendar: cal), 1461)
        XCTAssertEqual(AgeMath.ageInYears(from: birth, to: now, calendar: cal), 4)
    }

    func testNextAnniversaryLaterThisYear() {
        let birth = date(1990, 12, 25)
        let now = date(2024, 6, 1)
        let next = AgeMath.nextAnniversary(of: birth, after: now, calendar: cal)
        XCTAssertEqual(next, date(2024, 12, 25))
        XCTAssertEqual(AgeMath.daysUntilNextAnniversary(of: birth, from: now, calendar: cal), 207)
        // Turning 34 on that date.
        XCTAssertEqual(AgeMath.upcomingAnniversaryNumber(of: birth, from: now, calendar: cal), 34)
    }

    func testNextAnniversaryRollsToNextYearWhenPassed() {
        let birth = date(1990, 3, 10)
        let now = date(2024, 6, 1) // already past March
        let next = AgeMath.nextAnniversary(of: birth, after: now, calendar: cal)
        XCTAssertEqual(next, date(2025, 3, 10))
    }

    func testAnniversaryTodayIsZeroDaysAway() {
        let birth = date(1990, 6, 1)
        let now = date(2024, 6, 1, 9, 0, 0)
        XCTAssertEqual(AgeMath.daysUntilNextAnniversary(of: birth, from: now, calendar: cal), 0)
    }

    func testDateReachingAge() {
        let birth = date(1990, 5, 14)
        XCTAssertEqual(AgeMath.dateReachingAge(50, birth: birth, calendar: cal), date(2040, 5, 14))
        XCTAssertNil(AgeMath.dateReachingAge(-1, birth: birth, calendar: cal))
    }

    func testAgeGapInDaysIsSymmetric() {
        let a = date(1990, 1, 1)
        let b = date(1990, 1, 11)
        XCTAssertEqual(AgeMath.ageGapInDays(a, b, calendar: cal), 10)
        XCTAssertEqual(AgeMath.ageGapInDays(b, a, calendar: cal), 10)
    }

    func testAgeGapBreakdownOlderMinusYounger() {
        let older = date(1988, 2, 1)
        let younger = date(1990, 5, 15)
        let gap = AgeMath.ageGapBreakdown(older, younger, calendar: cal)
        XCTAssertEqual(gap.years, 2)
        XCTAssertEqual(gap.months, 3)
        XCTAssertEqual(gap.days, 14)
    }

    func testShortStringOmitsZeroComponents() {
        // Leading zero years/months are dropped; days only shown when non-zero or nothing else is.
        XCTAssertEqual(AgeMath.AgeBreakdown(years: 0, months: 0, days: 5, hours: 0, minutes: 0, seconds: 0).shortString, "5d")
        XCTAssertEqual(AgeMath.AgeBreakdown(years: 2, months: 0, days: 0, hours: 0, minutes: 0, seconds: 0).shortString, "2y")
        XCTAssertEqual(AgeMath.AgeBreakdown(years: 2, months: 3, days: 14, hours: 0, minutes: 0, seconds: 0).shortString, "2y 3m 14d")
        // Everything zero still yields a sensible "0d".
        XCTAssertEqual(AgeMath.AgeBreakdown(years: 0, months: 0, days: 0, hours: 0, minutes: 0, seconds: 0).shortString, "0d")
    }
}
