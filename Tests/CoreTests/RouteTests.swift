import Foundation
import XCTest
@testable import NowMindfulCore

final class RouteTests: XCTestCase {
    func testSupportedRoutesRoundTrip() {
        for route in [AppRoute.practice("hands-contact"), .companion, .widgetGuide] {
            XCTAssertEqual(AppRoute(url: route.url), route)
        }
        XCTAssertEqual(AppRoute.practice("hands-contact").url.absoluteString, "cikemindfulness://practice/hands-contact")
        XCTAssertEqual(AppRoute(url: URL(string: "CikeMindfulness://practice/hands-contact")!), .practice("hands-contact"))
    }

    func testActionHostsAreCaseInsensitiveWhilePracticeIDsRemainExact() {
        let routes: [(String, AppRoute)] = [
            ("cikemindfulness://PRACTICE/hands-contact", .practice("hands-contact")),
            ("CikeMindfulness://PrAcTiCe/sight-color", .practice("sight-color")),
            ("cikemindfulness://CoMpAnIoN", .companion),
            ("CIKEMINDFULNESS://WIDGET-GUIDE", .widgetGuide)
        ]
        for (raw, route) in routes {
            XCTAssertEqual(AppRoute(url: URL(string: raw)!), route, raw)
        }

        let invalid = [
            "cikemindfulness://PRACTICE/Hands-contact",
            "cikemindfulness://%50RACTICE/hands-contact",
            "cikemindfulness://PRACTICE:/hands-contact",
            "cikemindfulness://user@COMPANION",
            "cikemindfulness://WIDGET-GUIDE?x=1"
        ]
        for raw in invalid {
            XCTAssertNil(AppRoute(url: URL(string: raw)!), raw)
        }
    }

    func testEmptyOrOverflowingPortsAndEscapedActionsAreRejected() {
        let invalid = [
            "cikemindfulness://companion:",
            "cikemindfulness://practice:/hands-contact",
            "cikemindfulness://practice:99999999999999999999999999/hands-contact",
            "cikemindfulness://%63ompanion",
            "cikemindfulness://%70ractice/hands-contact"
        ]
        for raw in invalid {
            XCTAssertNil(AppRoute(url: URL(string: raw)!), raw)
        }
    }
    func testMalformedOrAmbiguousRoutesAreRejected() {
        let invalid = ["https://practice/hands-contact", "cikemindfulness://unknown", "cikemindfulness://practice", "cikemindfulness://practice/", "cikemindfulness://practice/hands-contact/extra", "cikemindfulness://practice/hands-contact/", "cikemindfulness://practice/hands%2Fcontact", "cikemindfulness://practice/%2E%2E", "cikemindfulness://practice/中文", "cikemindfulness://companion/extra", "cikemindfulness://companion/", "cikemindfulness://widget-guide?x=1", "cikemindfulness://companion#test", "cikemindfulness://user@companion", "cikemindfulness://companion:42", "cikemindfulness:///companion"]
        for raw in invalid {
            XCTAssertNil(AppRoute(url: URL(string: raw)!), raw)
        }
    }
}
