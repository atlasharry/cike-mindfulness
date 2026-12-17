import Foundation
import XCTest
@testable import NowMindfulCore

final class WidgetInvitationTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return calendar
    }

    func testTapChangesSenseAndWrapsWithoutChangingTheLockScreen() throws {
        let catalog = try PracticeCatalog.load()
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 9)))
        let initial = catalog.suggested(at: now, calendar: calendar)
        var choice: WidgetInvitation?
        var previous = initial
        var seen = Set<String>()
        for _ in catalog.practices {
            let next = try XCTUnwrap(WidgetInvitation.next(after: choice, in: catalog, at: now, calendar: calendar))
            let decoded = try JSONDecoder().decode(WidgetInvitation.self, from: JSONEncoder().encode(next))
            let current = try XCTUnwrap(decoded.resolve(in: catalog, at: now, calendar: calendar))
            XCTAssertNotEqual(previous.family, current.family)
            XCTAssertTrue(seen.insert(current.id).inserted)
            XCTAssertEqual(catalog.suggested(at: now, calendar: calendar), initial)
            choice = decoded
            previous = current
        }
        XCTAssertEqual(previous.id, initial.id)
    }

    func testChoiceExpiresAtEachLocalBoundaryAndOnZoneOrCatalogChange() throws {
        let catalog = try PracticeCatalog.load()
        for hour in [5, 11, 17, 23] {
            let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: 12,
                                                                       hour: hour, minute: 59, second: 57)))
            let pick = try XCTUnwrap(WidgetInvitation.next(after: nil, in: catalog, at: now, calendar: calendar))
            XCTAssertNotNil(pick.resolve(in: catalog, at: now.addingTimeInterval(2), calendar: calendar))
            let next = now.addingTimeInterval(3)
            XCTAssertNil(pick.resolve(in: catalog, at: next, calendar: calendar))
            XCTAssertNil(pick.resolve(in: catalog, at: now.addingTimeInterval(-1), calendar: calendar))
            XCTAssertNil(pick.resolve(in: catalog, at: now.addingTimeInterval(86400), calendar: calendar))
            XCTAssertEqual(WidgetInvitation.next(after: pick, in: catalog, at: next, calendar: calendar),
                           WidgetInvitation.next(after: nil, in: catalog, at: next, calendar: calendar))
            var moved = calendar
            moved.timeZone = TimeZone(identifier: "Asia/Singapore")!
            XCTAssertNil(pick.resolve(in: catalog, at: now, calendar: moved))
            XCTAssertNil(pick.resolve(in: .fallback, at: now, calendar: calendar))
            XCTAssertNil(WidgetInvitation.next(after: pick, in: .fallback, at: now, calendar: calendar))
        }
    }
}
