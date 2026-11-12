import XCTest
@testable import NowMindfulCore

final class PresentationCoordinatorTests: XCTestCase {
    func testRepeatedLinkKeepsTheCurrentVisitAndSupersedesEarlierQueuedRequests() {
        let practice = AppPresentation.practice("hands-contact")
        var state = PresentationCoordinator(initial: practice)
        XCTAssertNil(state.request(.widgetGuide))
        XCTAssertNil(state.request(.practice("hands-contact")))
        state.didAppear(practice)
        XCTAssertEqual(state.current, practice)
        XCTAssertNil(state.pendingRoute)

        XCTAssertNil(state.request(.practice("hands-contact")))
        XCTAssertEqual(state.current, practice)
        XCTAssertFalse(state.isDismissing)

        state.dismiss()
        XCTAssertNil(state.request(.practice("hands-contact")))
        XCTAssertEqual(state.didDismiss(), .practice("hands-contact"))
    }

    func testWarmSheetRouteWaitsForDismissalCompletion() {
        var state = PresentationCoordinator(initial: .sheet(.privacy))
        state.didAppear(.sheet(.privacy))
        XCTAssertNil(state.request(.practice("hands-contact")))
        XCTAssertNil(state.current)
        XCTAssertEqual(state.pendingRoute, .practice("hands-contact"))
        XCTAssertTrue(state.isDismissing)
        XCTAssertEqual(state.didDismiss(), .practice("hands-contact"))
        XCTAssertNil(state.pendingRoute)
        XCTAssertFalse(state.isDismissing)
    }

    func testFirstOnboardingRouteWaitsUntilPresentationAppearsThenDismisses() {
        var state = PresentationCoordinator(initial: .onboarding)
        XCTAssertNil(state.request(.practice("hands-contact")))
        XCTAssertEqual(state.current, .onboarding)
        XCTAssertFalse(state.isDismissing)
        state.didAppear(.onboarding)
        XCTAssertNil(state.current)
        XCTAssertTrue(state.isDismissing)
        XCTAssertEqual(state.didDismiss(), .practice("hands-contact"))
    }

    func testPracticeReplacementAndLatestRouteRemainQueuedDuringDismissal() {
        var state = PresentationCoordinator(initial: .practice("hands-contact"))
        state.didAppear(.practice("hands-contact"))
        XCTAssertNil(state.request(.companion))
        XCTAssertNil(state.request(.widgetGuide))
        XCTAssertNil(state.current)
        XCTAssertEqual(state.didDismiss(), .widgetGuide)
    }

    func testLocalSheetNavigationAlsoWaitsForDismissal() {
        var state = PresentationCoordinator(initial: .sheet(.companion))
        state.didAppear(.sheet(.companion))
        state.present(.sheet(.widgetGuide))
        XCTAssertNil(state.current)
        XCTAssertNil(state.didDismiss())
        XCTAssertEqual(state.current, .sheet(.widgetGuide))
    }

    func testRouteWithoutPresentationCanApplyImmediately() {
        var state = PresentationCoordinator()
        XCTAssertEqual(state.request(.companion), .companion)
        XCTAssertNil(state.pendingRoute)
    }

    func testHealthyCatalogResolvesOnlyKnownFallbackID() throws {
        let catalog = try PracticeCatalog.load()
        XCTAssertNil(catalog.practice(id: "sight-here"))
        XCTAssertEqual(catalog.routablePractice(id: "sight-here"), PracticeCatalog.fallback.practice(id: "sight-here"))
        XCTAssertEqual(catalog.routablePractice(id: "hands-contact"), catalog.practice(id: "hands-contact"))
        XCTAssertNil(catalog.routablePractice(id: "sight-unknown"))
    }
}
