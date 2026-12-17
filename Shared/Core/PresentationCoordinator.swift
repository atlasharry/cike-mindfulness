import Foundation

public enum AppSheet: String, Identifiable, Sendable {
    case companion, widgetGuide, evidence, privacy, history
    public var id: String { rawValue }
}

public enum AppPresentation: Equatable, Identifiable, Sendable {
    case onboarding
    case sit
    case practice(String)
    case sheet(AppSheet)
    public var id: String {
        switch self {
        case .onboarding: "onboarding"
        case .sit: "sit"
        case .practice(let id): "practice-\(id)"
        case .sheet(let sheet): "sheet-\(sheet.id)"
        }
    }
}

/// The next route can be applied only after the currently presented view has
/// completed dismissal. A first-launch route also waits for onboarding to appear.
public struct PresentationCoordinator: Sendable {
    public private(set) var current: AppPresentation?
    public private(set) var pendingRoute: AppRoute?
    public private(set) var practiceLinkRevision = 0
    public private(set) var isDismissing = false
    private var hasAppeared = false
    private var pendingPresentation: AppPresentation?

    public init(initial: AppPresentation? = nil) { current = initial }

    public mutating func present(_ destination: AppPresentation) {
        guard current != destination || isDismissing else { return }
        if current == nil && !isDismissing {
            current = destination
            hasAppeared = false
        } else {
            pendingPresentation = destination
            pendingRoute = nil
            if hasAppeared { dismiss() }
        }
    }

    public mutating func request(_ route: AppRoute) -> AppRoute? {
        // Returning from the Lock Screen to this practice keeps its existing visit.
        if case .practice(let id) = route, current == .practice(id) {
            practiceLinkRevision += 1
            pendingRoute = nil
            pendingPresentation = nil
            return nil
        }
        guard current != nil || isDismissing else { return route }
        pendingRoute = route
        pendingPresentation = nil
        if hasAppeared { dismiss() }
        return nil
    }

    public mutating func didAppear(_ destination: AppPresentation) {
        guard current == destination else { return }
        hasAppeared = true
        if pendingRoute != nil || pendingPresentation != nil { dismiss() }
    }

    public mutating func dismiss() {
        guard current != nil else { return }
        current = nil
        isDismissing = true
    }

    public mutating func didDismiss() -> AppRoute? {
        hasAppeared = false
        isDismissing = false
        current = pendingPresentation
        pendingPresentation = nil
        let route = pendingRoute
        pendingRoute = nil
        return route
    }
}
