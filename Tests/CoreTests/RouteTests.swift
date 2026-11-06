import Foundation
import XCTest
@testable import NowMindfulCore

final class RouteTests: XCTestCase {
    func testSupportedRoutesRoundTrip() {
        for route in [AppRoute.practice("hands-contact"), .companion, .widgetGuide] {
            XCTAssertEqual(AppRoute(url: route.url), route)
        }
        XCTAssertEqual(AppRoute.practice("hands-contact").url.absoluteString, "cikemindfulness://practice/hands-contact")
    }
    func testMalformedOrAmbiguousRoutesAreRejected() {
        let invalid = ["https://practice/hands-contact", "cikemindfulness://unknown", "cikemindfulness://practice", "cikemindfulness://practice/", "cikemindfulness://practice/hands-contact/extra", "cikemindfulness://practice/hands-contact/", "cikemindfulness://practice/hands%2Fcontact", "cikemindfulness://practice/%2E%2E", "cikemindfulness://practice/中文", "cikemindfulness://companion/extra", "cikemindfulness://companion/", "cikemindfulness://widget-guide?x=1", "cikemindfulness://companion#test", "cikemindfulness://user@companion", "cikemindfulness://companion:42", "cikemindfulness:///companion"]
        for raw in invalid {
            XCTAssertNil(AppRoute(url: URL(string: raw)!), raw)
        }
    }
}
