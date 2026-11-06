import Foundation

public enum AppRoute: Equatable, Sendable {
    case practice(String), companion, widgetGuide

    public init?(url: URL) {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.scheme?.lowercased() == "cikemindfulness",
              parts.user == nil, parts.password == nil, parts.port == nil,
              parts.query == nil, parts.fragment == nil else { return nil }
        switch parts.host {
        case "practice":
            let path = parts.percentEncodedPath
            guard path.hasPrefix("/"), isStableIdentifier(String(path.dropFirst())) else { return nil }
            self = .practice(String(path.dropFirst()))
        case "companion" where parts.percentEncodedPath.isEmpty:
            self = .companion
        case "widget-guide" where parts.percentEncodedPath.isEmpty:
            self = .widgetGuide
        default:
            return nil
        }
    }

    public var url: URL {
        var parts = URLComponents()
        parts.scheme = "cikemindfulness"
        switch self {
        case .practice(let id):
            parts.host = "practice"
            parts.path = "/" + id
        case .companion:
            parts.host = "companion"
        case .widgetGuide:
            parts.host = "widget-guide"
        }
        // URLComponents always produces a URL for these constant scheme/host values.
        return parts.url ?? URL(fileURLWithPath: "/")
    }
}
