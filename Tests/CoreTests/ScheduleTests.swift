import Foundation
import XCTest
@testable import NowMindfulCore

final class ScheduleTests: XCTestCase {
    private func calendar(_ zone: String = "Asia/Shanghai") -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        return calendar
    }
    private func date(_ value: String, _ calendar: Calendar) -> Date {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: value)!
    }
    private func catalog() throws -> PracticeCatalog {
        try CatalogFixture.make(practices: (0..<18).map { CatalogFixture.practice("practice-\($0)") })
    }
    func testFirstMomentCoversCurrentPeriodThenUsesCivilBoundaries() throws {
        let calendar = calendar()
        let now = date("2026-11-06 10:42:00", calendar)
        let catalog = try catalog()
        let moments = PracticeSchedule.moments(from: now, days: 2, catalog: catalog, calendar: calendar)
        XCTAssertEqual(moments.map(\.date), [now, date("2026-11-06 12:00:00", calendar), date("2026-11-06 18:00:00", calendar), date("2026-11-07 00:00:00", calendar), date("2026-11-07 06:00:00", calendar), date("2026-11-07 12:00:00", calendar), date("2026-11-07 18:00:00", calendar)])
        XCTAssertEqual(moments.map(\.practiceID), moments.map { catalog.suggested(at: $0.date, calendar: calendar).id })
        XCTAssertEqual(catalog.suggested(at: now, calendar: calendar), catalog.suggested(at: date("2026-11-06 11:59:59", calendar), calendar: calendar))
        guard moments.count >= 2 else { return XCTFail("Expected current period and next boundary") }
        XCTAssertNotEqual(moments[0].practiceID, moments[1].practiceID)
    }
    func testExactBoundaryAppearsOnceAndCrossesMonthAndYear() throws {
        let calendar = calendar()
        let now = date("2026-12-31 18:00:00", calendar)
        let moments = PracticeSchedule.moments(from: now, days: 2, catalog: try catalog(), calendar: calendar)
        XCTAssertEqual(moments.count, 5)
        XCTAssertEqual(Set(moments.map(\.date)).count, moments.count)
        guard moments.count >= 2 else { return XCTFail("Expected next calendar day") }
        XCTAssertEqual(moments[1].date, date("2027-01-01 00:00:00", calendar))
        XCTAssertEqual(moments.last?.date, date("2027-01-01 18:00:00", calendar))
    }
    func testSpringAndAutumnDSTKeepLocalSixHourBoundaries() throws {
        let calendar = calendar("America/New_York")
        for day in ["2026-03-08", "2026-11-01"] {
            let now = date("\(day) 00:00:00", calendar)
            let moments = PracticeSchedule.moments(from: now, days: 2, catalog: try catalog(), calendar: calendar)
            XCTAssertEqual(moments.count, 8)
            XCTAssertEqual(moments.map { calendar.component(.hour, from: $0.date) }, [0, 6, 12, 18, 0, 6, 12, 18])
            guard moments.count >= 2 else { return XCTFail("Expected next civil boundary") }
            XCTAssertEqual(moments[1].date.timeIntervalSince(now), day.contains("03-08") ? 5 * 3600 : 7 * 3600)
            XCTAssertTrue(zip(moments, moments.dropFirst()).allSatisfy { $0.date < $1.date })
        }
    }
    func testPreEpochDatesAreDeterministicAndInvalidDayCountsAreEmpty() throws {
        let calendar = calendar()
        let catalog = try catalog()
        let now = date("1965-01-01 01:00:00", calendar)
        let first = PracticeSchedule.moments(from: now, days: 3, catalog: catalog, calendar: calendar)
        XCTAssertEqual(first.count, 12)
        XCTAssertEqual(first.map(\.practiceID), PracticeSchedule.moments(from: now, days: 3, catalog: catalog, calendar: calendar).map(\.practiceID))
        XCTAssertTrue(first.allSatisfy { catalog.practice(id: $0.practiceID) != nil })
        XCTAssertTrue(PracticeSchedule.moments(from: now, days: 0, catalog: catalog, calendar: calendar).isEmpty)
        XCTAssertTrue(PracticeSchedule.moments(from: now, days: -3, catalog: catalog, calendar: calendar).isEmpty)
        XCTAssertEqual(catalog.suggested(at: now, calendar: calendar), catalog.suggested(at: now, calendar: calendar))
    }
    func testMidnightDSTDoesNotAddAnExtraCalendarDay() throws {
        let calendar = calendar("America/Havana")
        // Midnight is skipped on this date; the day starts at 01:00.
        let start = calendar.startOfDay(for: date("2026-03-08 12:00:00", calendar))
        let moments = PracticeSchedule.moments(from: start, days: 2, catalog: try catalog(), calendar: calendar)
        XCTAssertEqual(moments.count, 8)
        XCTAssertEqual(moments.map { calendar.component(.day, from: $0.date) }, [8, 8, 8, 8, 9, 9, 9, 9])
    }

    func testLeapDayHasFourPeriods() throws {
        let calendar = calendar()
        let moments = PracticeSchedule.moments(from: date("2028-02-28 23:59:59", calendar), days: 3, catalog: try catalog(), calendar: calendar)
        XCTAssertEqual(moments.count, 9)
        XCTAssertEqual(moments.filter { calendar.component(.day, from: $0.date) == 29 }.count, 4)
        let last = try XCTUnwrap(moments.last)
        XCTAssertEqual(calendar.component(.month, from: last.date), 3)
    }

    func testNextBoundaryMatchesExplicitTransitionsAndTimeline() throws {
        let formatter = ISO8601DateFormatter()
        let catalog = try catalog()
        let cases = [
            ("Asia/Shanghai", "2026-11-06T02:42:00Z", "2026-11-06T04:00:00Z"),
            ("Asia/Shanghai", "2026-11-06T04:00:00Z", "2026-11-06T10:00:00Z"),
            ("Asia/Shanghai", "2026-12-31T10:00:00Z", "2026-12-31T16:00:00Z"),
            ("Asia/Shanghai", "2026-12-31T16:00:00Z", "2026-12-31T22:00:00Z"),
            ("Asia/Shanghai", "2028-02-29T15:59:59Z", "2028-02-29T16:00:00Z"),
            ("Asia/Shanghai", "1965-01-01T01:00:00Z", "1965-01-01T04:00:00Z"),
            ("America/New_York", "2026-03-08T06:59:59Z", "2026-03-08T10:00:00Z"),
            ("America/New_York", "2026-11-01T05:59:59Z", "2026-11-01T11:00:00Z"),
            // Havana skips midnight in spring and repeats it in autumn.
            ("America/Havana", "2026-03-08T04:59:59Z", "2026-03-08T05:00:00Z"),
            ("America/Havana", "2026-03-08T05:00:00Z", "2026-03-08T10:00:00Z"),
            ("America/Havana", "2025-11-02T03:59:59Z", "2025-11-02T04:00:00Z"),
            ("America/Havana", "2025-11-02T04:00:00Z", "2025-11-02T11:00:00Z"),
            ("America/Havana", "2025-11-02T05:00:00Z", "2025-11-02T11:00:00Z")
        ]
        for (zone, current, next) in cases {
            let calendar = calendar(zone)
            let now = try XCTUnwrap(formatter.date(from: current))
            let expected = try XCTUnwrap(formatter.date(from: next))
            let boundary = PracticeSchedule.nextBoundary(after: now, calendar: calendar)
            XCTAssertEqual(boundary, expected, "\(zone), \(current)")
            XCTAssertEqual(boundary, PracticeSchedule.moments(from: now, days: 2, catalog: catalog, calendar: calendar).dropFirst().first?.date)
        }
    }

    func testNextBoundaryRejectsNonfiniteDates() {
        for interval in [Double.nan, Double.infinity, -Double.infinity] {
            XCTAssertNil(PracticeSchedule.nextBoundary(after: Date(timeIntervalSinceReferenceDate: interval), calendar: calendar()))
        }
    }
}
