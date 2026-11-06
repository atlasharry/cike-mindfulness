import Foundation
import XCTest
@testable import NowMindfulCore

struct CatalogFixture {
    static var source: [String: Any] {
        ["id": "test-source", "kind": "guidance", "title": "测试来源", "author": "作者", "year": "2020", "url": "https://example.com/guide", "summary": "来源概述", "limitation": "未验证微练习效果"]
    }
    static func practice(_ id: String = "hands-contact") -> [String: Any] {
        ["id": id, "family": "hands", "title": "感受接触", "subtitle": "此刻的感觉", "invitation": "感受手掌的接触", "durationSeconds": 30, "steps": [["text": "注意手掌接触", "durationSeconds": 10], ["text": "走神后轻轻返回", "durationSeconds": 10], ["text": "带着觉察继续", "durationSeconds": 10]], "purpose": "注意身体感觉", "context": "坐着或站着", "sourceIDs": ["test-source"], "evidenceNote": "原创日常改编", "closing": "继续刚才的事"]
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
    func testDuplicatePracticeAndSourceIDsAreRejected() throws {
        XCTAssertThrowsError(try CatalogFixture.make(practices: [CatalogFixture.practice(), CatalogFixture.practice()]))
        XCTAssertThrowsError(try CatalogFixture.make(sources: [CatalogFixture.source, CatalogFixture.source]))
    }
    func testMissingReferencesAndInvalidDurationsAreRejected() throws {
        var practice = CatalogFixture.practice()
        practice["sourceIDs"] = ["missing"]
        XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
        practice = CatalogFixture.practice()
        practice["durationSeconds"] = 31
        XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
        practice = CatalogFixture.practice()
        practice["steps"] = [["text": "内容", "durationSeconds": -1], ["text": "内容", "durationSeconds": 10], ["text": "内容", "durationSeconds": 21]]
        XCTAssertThrowsError(try CatalogFixture.make(practices: [practice]))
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
    func testBundledCatalogHasEighteenPracticesAndLinkedEvidence() throws {
        let catalog = try PracticeCatalog.load()
        XCTAssertEqual(catalog.practices.count, 18)
        for family in PracticeFamily.allCases {
            XCTAssertEqual(catalog.practices(in: family).count, 3)
        }
        for practice in catalog.practices {
            XCTAssertEqual(catalog.sources(for: practice).count, practice.sourceIDs.count)
            XCTAssertEqual(AppRoute(url: AppRoute.practice(practice.id).url), .practice(practice.id))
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
        XCTAssertEqual(practice.steps.reduce(0) { $0 + $1.durationSeconds }, practice.durationSeconds)
        XCTAssertFalse(practice.invitation.isEmpty)
    }
}
