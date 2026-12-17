import XCTest
@testable import NowMindfulCore

final class JournalTests: XCTestCase {
    @MainActor func testForegroundClockCapsExpiryAndExcludesPause() throws {
        let suite = "test.journal." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let date = Date(timeIntervalSince1970: 1_792_188_000)
        let journal = PracticeJournal(defaults: defaults)
        let id = UUID()
        journal.begin(id: id,practiceID:"breath-rest",occasion:.breakTime,limit:60,uptime:0,date:date)
        journal.finish(id,uptime:22)
        journal.begin(id: id,practiceID:"breath-rest",occasion:.breakTime,limit:38,uptime:300,date:date.addingTimeInterval(300))
        journal.finish(id,uptime:350)
        journal.finish(id,uptime:800)
        let restored = PracticeJournal(defaults: defaults)
        let visit = try XCTUnwrap(restored.visits.first)
        XCTAssertEqual(restored.visits.count,1)
        XCTAssertEqual(visit.spans.count,2)
        XCTAssertEqual(visit.duration,60)
        XCTAssertEqual(visit.occasion,.breakTime)
        restored.remove(id)
        XCTAssertTrue(PracticeJournal(defaults: defaults).visits.isEmpty)
    }

    func testMonthBoundaryAndHourTotals() throws {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Shanghai"))
        let t = try XCTUnwrap(c.date(from: DateComponents(year: 2026,month:11,day:30,hour:23,minute:59,second:34)))
        let v = JournalVisit(id: UUID(),practiceID:nil,occasionID:nil,soundID:"rain",spans:[ActiveSpan(start:t,seconds:90)])
        let now=t.addingTimeInterval(60)
        let day = JournalReport([v],around:now,scale:.day,calendar:c)
        XCTAssertEqual(day.bins[0].sit,64)
        XCTAssertEqual(day.hourVisits(0).first?.duration,64)
        let week = JournalReport([v],around:now,scale:.week,calendar:c)
        XCTAssertEqual(week.total.seconds,90)
        XCTAssertEqual(week.bins[0].sit,26)
        XCTAssertEqual(week.bins[1].sit,64)
        XCTAssertEqual(week.heat[0][5].sit,26)
        XCTAssertEqual(week.heat[1][0].sit,64)
        let month = JournalReport([v],around:now,scale:.month,calendar:c)
        XCTAssertEqual(month.days.count,31)
        XCTAssertEqual(month.bins[0].sit,64)
        XCTAssertEqual(month.total.practice,0)
    }

    func testEveryPracticeIsReachableByASituation() throws {
        let catalog = try PracticeCatalog.load()
        XCTAssertEqual(Set(Occasion.allCases.flatMap(\.suggestions)),Set(catalog.practices.map(\.id)))
        XCTAssertEqual(catalog.matching("运动呼吸",in:catalog.practices).first?.id,"breath-exercise")
        XCTAssertEqual(catalog.matching("吃饭目光",in:catalog.practices).first?.id,"sight-meal")
        XCTAssertEqual(AppRoute(url: AppRoute.now.url),.now)
    }
}
