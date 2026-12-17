import Foundation
import XCTest
@testable import NowMindfulCore

final class HomePracticeSelectionTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return value
    }
    private func date(_ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 13, hour: hour))!
    }

    func testReturningToScheduledFamilyKeepsItsNonFirstInvitation() throws {
        let catalog = try PracticeCatalog.load()
        // Adding a day to the rotation must not move the test to a first
        // invitation. Locate the same non-first sight practice in any cycle.
        let now = try XCTUnwrap((0..<PracticeCatalog.dailyChoices.count)
            .compactMap { calendar.date(byAdding: .day, value: $0, to: date(10)) }
            .first { catalog.suggested(at: $0, calendar: calendar).id == "sight-room" })
        var selection = HomePracticeSelection()
        let initial = selection.suggestion(in: catalog, at: now, calendar: calendar)
        XCTAssertEqual(initial.id, "sight-room")
        XCTAssertNotEqual(initial.id, catalog.practices(in: initial.family).first?.id)
        selection.select(.hands, in: catalog, at: now, calendar: calendar)
        XCTAssertEqual(selection.suggestion(in: catalog, at: now, calendar: calendar).id, "hands-contact")
        selection.select(initial.family, in: catalog, at: now, calendar: calendar)
        XCTAssertEqual(selection.suggestion(in: catalog, at: now, calendar: calendar), initial)
    }

    func testCivilRefreshRunsUntilManualChoiceAndNewModelUsesCurrentPeriod() throws {
        let catalog = try PracticeCatalog.load()
        var selection = HomePracticeSelection()
        let earlier = selection.suggestion(in: catalog, at: date(10), calendar: calendar)
        let later = selection.suggestion(in: catalog, at: date(12), calendar: calendar)
        XCTAssertNotEqual(earlier, later)
        XCTAssertEqual(later, catalog.suggested(at: date(12), calendar: calendar))

        selection.select(.hands, in: catalog, at: date(12), calendar: calendar)
        let manual = selection.suggestion(in: catalog, at: date(12), calendar: calendar)
        XCTAssertEqual(selection.suggestion(in: catalog, at: date(18), calendar: calendar), manual)
        selection.select(later.family, in: catalog, at: date(18), calendar: calendar)
        XCTAssertEqual(selection.suggestion(in: catalog, at: date(18), calendar: calendar), later)

        selection = HomePracticeSelection()
        XCTAssertEqual(selection.suggestion(in: catalog, at: date(18), calendar: calendar),
                       catalog.suggested(at: date(18), calendar: calendar))
    }

    func testUnavailableFamilyKeepsTheFallbackPractice() {
        var selection = HomePracticeSelection()
        let catalog = PracticeCatalog.fallback
        let initial = selection.suggestion(in: catalog, at: date(10), calendar: calendar)
        selection.select(.hands, in: catalog, at: date(10), calendar: calendar)
        XCTAssertEqual(selection.suggestion(in: catalog, at: date(10), calendar: calendar), initial)
    }
}
