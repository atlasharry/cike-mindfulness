import Foundation
import XCTest
@testable import NowMindfulCore

struct CatalogFixture {
    static var source: [String: Any] {
        ["id": "test-source", "kind": "guidance", "title": "测试来源", "author": "作者", "year": "2020", "url": "https://example.com/guide", "summary": "来源概述", "limitation": "未验证微练习效果"]
    }
    static func practice(_ id: String = "hands-contact") -> [String: Any] {
        ["id": id, "family": "hands", "title": "感受接触", "subtitle": "此刻的感觉", "invitation": "感受手掌的接触", "anchorText": "留意手掌的一处接触。", "supportText": "走神后，再轻轻回来。", "steps": [["text": "注意手掌接触"], ["text": "走神后轻轻返回"], ["text": "带着觉察继续"]], "purpose": "注意身体感觉", "context": "坐着或站着", "sourceIDs": ["test-source"], "evidenceNote": "原创日常改编", "closing": "继续刚才的事"]
    }
    static func make(practices: [[String: Any]]? = nil, sources: [[String: Any]]? = nil) throws -> PracticeCatalog {
        try PracticeCatalog(practicesData: JSONSerialization.data(withJSONObject: practices ?? [practice()]), sourcesData: JSONSerialization.data(withJSONObject: sources ?? [source]))
    }
}

final class CatalogTests: XCTestCase {
    func testValidCatalogLinksSourcesAndFiltersFamilies() throws {
        let catalog = try CatalogFixture.make()
        let practice = try XCTUnwrap(catalog.practice(id: "hands-contact"))
        XCTAssertEqual(catalog.practices(in: .hands), [practice])
        XCTAssertTrue(catalog.practices(in: .feet).isEmpty)
        XCTAssertEqual(catalog.sources(for: practice).map(\.id), ["test-source"])
        XCTAssertNil(catalog.practice(id: "unknown"))
    }
    func testAvailableFamiliesFollowTheCatalogInStableOrder() throws {
        XCTAssertEqual(try PracticeCatalog.load().availableFamilies, PracticeFamily.allCases)
        XCTAssertEqual(PracticeCatalog.fallback.availableFamilies, [.sight])

        var sound = CatalogFixture.practice("sound-one")
        sound["family"] = "sound"
        var secondSound = CatalogFixture.practice("sound-two")
        secondSound["family"] = "sound"
        let subset = try CatalogFixture.make(practices: [sound, CatalogFixture.practice(), secondSound])
        XCTAssertEqual(subset.availableFamilies, [.hands, .sound])
    }

    func testDuplicatePracticeAndSourceIDsAreRejected() throws {
        XCTAssertThrowsError(try CatalogFixture.make(practices: [CatalogFixture.practice(), CatalogFixture.practice()]))
        XCTAssertThrowsError(try CatalogFixture.make(sources: [CatalogFixture.source, CatalogFixture.source]))
    }
    func testMissingReferencesAndEmptyAnchorsAreRejected() throws {
        var practice = CatalogFixture.practice()
        practice["sourceIDs"] = ["missing"]
        XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
        for field in ["anchorText", "supportText"] {
            practice = CatalogFixture.practice()
            practice.removeValue(forKey: field)
            XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
            practice[field] = " \n "
            XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
        }
        practice = CatalogFixture.practice()
        practice["steps"] = [["text": "内容"], ["text": "  "], ["text": "内容"]]
        XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
    }
    func testCatalogNeedsNoDurationAndEncodesOnlyGuidanceText() throws {
        let practice = try XCTUnwrap(CatalogFixture.make().practices.first)
        let encoded = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(practice)) as? [String: Any])
        XCTAssertNil(encoded["durationSeconds"])
        XCTAssertEqual(encoded["anchorText"] as? String, "留意手掌的一处接触。")
        XCTAssertEqual(encoded["supportText"] as? String, "走神后，再轻轻回来。")
        let steps = try XCTUnwrap(encoded["steps"] as? [[String: Any]])
        XCTAssertTrue(steps.allSatisfy { Set($0.keys) == ["text"] })
    }
    func testMalformedEmptyAndUnsafeCatalogsAreRejected() throws {
        XCTAssertThrowsError(try CatalogFixture.make(practices: []))
        XCTAssertThrowsError(try CatalogFixture.make(sources: []))
        XCTAssertThrowsError(try PracticeCatalog(practicesData: Data("{}".utf8), sourcesData: Data("[]".utf8)))
        var practice = CatalogFixture.practice()
        practice["id"] = "unsafe/path"
        XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
        practice = CatalogFixture.practice()
        practice["invitation"] = String(repeating: "字", count: 17)
        XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
        var source = CatalogFixture.source
        source["url"] = "javascript:alert(1)"
        XCTAssertThrowsError(try CatalogFixture.make(sources: [source]))
    }
    func testInvitationLengthMatchesTheReleaseCodePointLimit() throws {
        let boundaryInvitations = [
            ("ASCII", String(repeating: "a", count: 16)),
            ("Chinese", String(repeating: "看", count: 16)),
            ("non-BMP", String(repeating: "🌿", count: 16)),
            ("combining marks", String(repeating: "e\u{0301}", count: 8)),
            ("ZWJ emoji", String(repeating: "👩\u{200D}🌾", count: 5) + "a")
        ]
        for (label, invitation) in boundaryInvitations {
            var practice = CatalogFixture.practice()
            practice["invitation"] = invitation
            XCTAssertNoThrow(try CatalogFixture.make(practices: [practice]), "16 code points: \(label)")
            practice["invitation"] = invitation + "a"
            XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]), "17 code points: \(label)")
        }
    }
    func testBundledCatalogHasSixtySixPracticesAndLinkedEvidence() throws {
        let catalog = try PracticeCatalog.load()
        let stableIDs: Set<String> = [
            "hands-contact", "hands-weight", "hands-move", "feet-ground", "feet-pressure", "feet-shift",
            "sound-near", "sound-layers", "sound-return", "sight-color", "sight-edge", "sight-room",
            "breath-arrival", "breath-place", "breath-return", "emotion-name", "emotion-room", "emotion-next",
            "hands-cup", "hands-message", "feet-commute", "feet-bed", "sound-gap", "sound-night",
            "sight-window", "sight-first", "breath-rest", "breath-begin", "emotion-weather", "emotion-tomorrow",
            "hands-seam", "hands-scroll", "feet-shoes", "feet-scan", "sound-rhythm", "sound-open",
            "sight-space", "sight-detail", "breath-sound", "breath-speech", "emotion-kindness", "emotion-pleasant",
            "hands-wait", "feet-queue", "sound-wait", "sight-loading", "breath-wait", "emotion-wait",
            "hands-meeting", "feet-meeting", "sound-meeting", "sight-meeting", "breath-meeting", "emotion-meeting",
            "hands-meal", "feet-meal", "sound-meal", "sight-meal", "breath-meal", "emotion-meal",
            "hands-exercise", "feet-exercise", "sound-exercise", "sight-exercise", "breath-exercise", "emotion-exercise",
        ]
        XCTAssertEqual(Set(catalog.practices.map(\.id)), stableIDs)
        for family in PracticeFamily.allCases {
            XCTAssertEqual(catalog.practices(in: family).count, 11)
        }
        for practice in catalog.practices {
            XCTAssertFalse(practice.anchorText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(practice.supportText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            XCTAssertFalse(practice.sourceIDs.isEmpty)
            XCTAssertEqual(catalog.sources(for: practice).count, practice.sourceIDs.count)
            XCTAssertEqual(AppRoute(url: AppRoute.practice(practice.id).url), .practice(practice.id))
        }
    }
    func testSourceURLPortsMatchTheReleaseValidationRange() throws {
        for url in ["https://example.org:65536/article",
                    "https://example.org:999999999999999999999999/article",
                    "https://[2001:db8::1]:65536/article"] {
            var source = CatalogFixture.source
            source["url"] = url
            XCTAssertThrowsError(try CatalogFixture.make(sources: [source]), url)
        }
        for url in ["https://example.org/article", "https://example.org:/article",
                    "https://example.org:000443/article", "https://example.org:0/article",
                    "https://example.org:65535/article", "https://[2001:db8::1]:8443/article"] {
            var source = CatalogFixture.source
            source["url"] = url
            XCTAssertNoThrow(try CatalogFixture.make(sources: [source]), url)
        }
    }
    func testMissingBundleResourcesThrowWithoutBreakingFallback() {
        XCTAssertThrowsError(try PracticeCatalog.load(bundle: Bundle(for: CatalogTests.self)))
        XCTAssertFalse(PracticeCatalog.fallback.practices.isEmpty)
    }
    func testFallbackAlwaysOffersUsablePractice() throws {
        let catalog = PracticeCatalog.fallback
        let practice = catalog.suggested(at: Date(timeIntervalSince1970: 0))
        XCTAssertEqual(catalog.practice(id: practice.id), practice)
        let encoded = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(practice)) as? [String: Any])
        XCTAssertNotNil(encoded["anchorText"])
        XCTAssertNotNil(encoded["supportText"])
        XCTAssertNil(encoded["durationSeconds"])
        XCTAssertFalse(practice.invitation.isEmpty)
    }
}
