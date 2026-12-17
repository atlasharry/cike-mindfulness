import Foundation
import XCTest
@testable import NowMindfulCore

final class DiscoveryTests: XCTestCase {
    func testEachSetOfSixSwipesIncludesEverySenseWithoutLosingAnyPractice() throws {
        let catalog = try PracticeCatalog.load()
        let order = catalog.suggestions(for: nil)
        XCTAssertEqual(order, catalog.readingOrder)
        XCTAssertEqual(Set(order), Set(catalog.practices))
        XCTAssertEqual(order.count, catalog.practices.count)
        let repeated = order + order.prefix(5)
        for start in order.indices {
            XCTAssertEqual(Set(repeated[start..<(start + 6)].map(\.family)), Set(PracticeFamily.allCases))
        }
        XCTAssertEqual(PracticeCatalog.fallback.readingOrder, PracticeCatalog.fallback.practices)
    }

    func testChoosingASenseRespectsFeelingAndCanRestoreTheCurrentPeriod() throws {
        let catalog = try PracticeCatalog.load()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let later = date.addingTimeInterval(86400)
        var selection = HomePracticeSelection()
        XCTAssertFalse(selection.hasManualChoice)
        for mood in Feeling.allCases {
            selection.choose(mood, in: catalog)
            for family in catalog.availableFamilies {
                selection.select(family, in: catalog, at: date, feeling: mood)
                let current = selection.suggestion(in: catalog, at: date)
                XCTAssertEqual(current.family, family)
                XCTAssertTrue(mood.suggestions.contains(current.id))
                XCTAssertTrue(selection.hasManualChoice)
            }
        }
        selection.choose(nil, in: catalog)
        XCTAssertFalse(selection.hasManualChoice)
        XCTAssertEqual(selection.suggestion(in: catalog, at: later), catalog.suggested(at: later))
    }

    func testShortlistsUseDistinctAvailableEntries() throws {
        let catalog = try PracticeCatalog.load()
        for ids in Feeling.allCases.map(\.suggestions) + Occasion.allCases.map(\.suggestions) {
            XCTAssertGreaterThanOrEqual(ids.count, 4)
            XCTAssertEqual(Set(ids).count, ids.count)
            XCTAssertEqual(ids.compactMap(catalog.practice(id:)).map(\.id), ids)
        }
    }
    func testFeelingCanBeExploredAndClearedWithoutChangingDailyChoice() throws {
        let catalog = try PracticeCatalog.load()
        let date = Date()
        var selection = HomePracticeSelection()
        let initial = selection.suggestion(in: catalog, at: date)
        for mood in Feeling.allCases {
            selection.choose(mood, in: catalog)
            for expected in mood.suggestions + [mood.suggestions[0]] {
                XCTAssertEqual(selection.suggestion(in: catalog, at: date).id, expected)
                selection.advance(feeling: mood, in: catalog, at: date)
            }
            selection.choose(nil, in: catalog)
            XCTAssertEqual(selection.suggestion(in: catalog, at: date), initial)
        }
    }
    func testOfflineFallbackAndContextualSearch() throws {
        let fallback = PracticeCatalog.fallback
        var selection = HomePracticeSelection()
        selection.choose(.tired, in: fallback)
        selection.advance(feeling: .tired, in: fallback, at: .now)
        XCTAssertEqual(selection.suggestion(in: fallback, at: .now).id, "sight-here")
        let catalog = try PracticeCatalog.load()
        XCTAssertEqual(catalog.matching(" 睡前 脚下 ", in: catalog.practices).map(\.id), ["feet-bed"])
        XCTAssertEqual(catalog.matching("  ", in: catalog.practices), catalog.practices)
        XCTAssertTrue(catalog.matching("杯子", in: catalog.practices(in: .sound)).isEmpty)
    }
}

extension DiscoveryTests {
    func testSwipingInEitherDirectionWrapsWithinTheCurrentSelection() throws {
        let catalog = try PracticeCatalog.load()
        let date = Date()
        for mood in [nil] + Feeling.allCases.map(Optional.some) {
            let options = catalog.suggestions(for: mood)
            var selection = HomePracticeSelection()
            selection.choose(mood, in: catalog)
            let initial = selection.suggestion(in: catalog, at: date)
            let first = try XCTUnwrap(options.firstIndex(of: initial))
            selection.advance(feeling: mood, in: catalog, at: date, direction: 0)
            XCTAssertEqual(selection.suggestion(in: catalog, at: date), initial)
            for offset in 1...options.count {
                selection.advance(feeling: mood, in: catalog, at: date, direction: -1)
                let previous = options[(first - offset + options.count) % options.count]
                XCTAssertEqual(selection.suggestion(in: catalog, at: date), previous)
            }
            selection.advance(feeling: mood, in: catalog, at: date)
            selection.advance(feeling: mood, in: catalog, at: date, direction: -1)
            XCTAssertEqual(selection.suggestion(in: catalog, at: date), initial)
        }
        var fallback = HomePracticeSelection()
        fallback.advance(feeling: nil, in: .fallback, at: date, direction: -1)
        XCTAssertEqual(fallback.suggestion(in: .fallback, at: date).id, "sight-here")
    }

    func testEachMoodAndOccasionHasEveryFamilyToChooseFrom() throws {
        let catalog = try PracticeCatalog.load()
        for mood in Feeling.allCases {
            XCTAssertEqual(Set(catalog.suggestions(for: mood).map(\.family)), Set(PracticeFamily.allCases), mood.title)
        }
        for moment in Occasion.allCases {
            let choices = moment.suggestions.compactMap(catalog.practice(id:))
            XCTAssertEqual(Set(choices.map(\.family)), Set(PracticeFamily.allCases), moment.title)
        }
    }

    func testSearchCombinesIntentAndFamilyAndKeepsTheFilteredOrder() throws {
        let catalog = try PracticeCatalog.load()
        let all = catalog.practices
        XCTAssertEqual(catalog.matching("睡不着，脚底", in: all).map(\.id), ["feet-bed"])
        XCTAssertEqual(catalog.matching("地铁 视觉", in: all).map(\.id), ["sight-room", "sight-space"])
        XCTAssertEqual(catalog.matching("身体扫描", in: all).map(\.id), ["feet-scan"])
        XCTAssertTrue(catalog.matching("睡前放松", in: all).contains { $0.id == "feet-bed" })
        XCTAssertTrue(catalog.matching("微信", in: all).contains { $0.id == "hands-message" })
        XCTAssertTrue(catalog.matching("紧张 呼吸", in: all).contains { $0.id == "breath-rest" })
        let selection = ["feet-bed", "sound-night", "hands-message"].compactMap(catalog.practice(id:))
        XCTAssertEqual(catalog.matching("晚安", in: selection).map(\.id), ["feet-bed", "sound-night"])
        XCTAssertTrue(catalog.matching("睡觉 双手", in: selection).isEmpty)
    }

    func testChineseSceneAndSenseSearchWithoutSpaces() throws {
        let catalog = try PracticeCatalog.load()
        let entries = catalog.practices
        for (joined, split) in [("睡前呼吸", "睡前 呼吸"), ("脚底睡前", "脚底 睡前"),
                                ("紧张呼吸", "紧张 呼吸"), ("地铁视觉", "地铁 视觉")] {
            let expected = catalog.matching(split, in: entries)
            XCTAssertFalse(expected.isEmpty)
            XCTAssertEqual(catalog.matching(joined, in: entries), expected)
        }
        XCTAssertEqual(catalog.matching("睡前呼吸", in: entries).map(\.id), ["breath-return"])
        XCTAssertTrue(catalog.matching("睡前呼吸", in: catalog.practices(in: .hands)).isEmpty)
        for entry in entries {
            XCTAssertTrue(catalog.matching(entry.title, in: entries).contains(entry), entry.id)
        }
    }

    func testWaitingAndAfterMeetingSearchRecognizeEverydayChinese() throws {
        let catalog = try PracticeCatalog.load()
        let all = catalog.practices
        for (query, id) in [("排队脚下", "feet-queue"), ("等页面打开 触觉", "hands-wait"),
                            ("等消息心绪", "emotion-wait"), ("会后呼吸", "breath-meeting"),
                            ("挂电话听觉", "sound-meeting"), ("开完会 眼睛", "sight-meeting")] {
            XCTAssertEqual(catalog.matching(query, in: all).map(\.id), [id], query)
        }
        for occasion in [Occasion.waiting, .afterMeeting] {
            let matches = catalog.matching(occasion.title, in: all)
            XCTAssertEqual(Set(matches.map(\.id)), Set(occasion.suggestions))
        }
    }

    func testSpecificSensesTakePriorityOverIncidentalWords() throws {
        let catalog = try PracticeCatalog.load()
        let all = catalog.practices
        XCTAssertEqual(catalog.matching("地铁触感", in: all).map(\.id), ["hands-seam"])
        XCTAssertEqual(catalog.matching("平静 眼睛", in: all).map(\.id), ["sight-detail"])
        XCTAssertEqual(catalog.matching("心情", in: all), catalog.practices(in: .emotion))
        XCTAssertTrue(catalog.matching("心情不好", in: all).contains { $0.id == "feet-ground" })
        for phrase in ["手心", "脚底", "聆听", "观察", "呼吸", "情绪"] {
            let results = catalog.matching(phrase, in: all)
            XCTAssertEqual(Set(results.map(\.family)).count, 1, phrase)
        }
    }

    func testDailyRotationCoversCatalogWithoutRepeatingASenseWithinADay() throws {
        let catalog = try PracticeCatalog.load()
        let rows = PracticeCatalog.dailyChoices
        XCTAssertEqual(Set(rows.flatMap { $0 }), Set(catalog.practices.map(\.id)))
        for row in rows {
            XCTAssertEqual(row.count, 4)
            XCTAssertEqual(Set(row.compactMap(catalog.practice(id:)).map(\.family)).count, 4)
            XCTAssertTrue(row[0] != "sight-first" && row[0] != "breath-begin")
            XCTAssertTrue(Set(row[1...2]).isDisjoint(with: ["feet-bed", "sound-night", "emotion-tomorrow"]))
        }
    }
}
