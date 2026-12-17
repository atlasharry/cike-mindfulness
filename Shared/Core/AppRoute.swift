import Foundation

public enum AppRoute: Equatable, Sendable {
    case practice(String), companion, widgetGuide, now

    public init?(url: URL) {
        guard let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let scheme = parts.scheme, scheme.lowercased() == "cikemindfulness",
              let host = parts.host else { return nil }
        let path = parts.percentEncodedPath
        // The parsed port may be nil for an explicit empty or overflowing port.
        // Match the whole URL so only a literal action host and its path can enter the app.
        guard url.absoluteString == "\(scheme)://\(host)\(path)" else { return nil }
        switch host.lowercased() {
        case "practice":
            let id = String(path.dropFirst())
            guard path.hasPrefix("/"), isStableIdentifier(id) else { return nil }
            self = .practice(id)
        case "now" where path.isEmpty:
            self = .now
        case "companion" where path.isEmpty:
            self = .companion
        case "widget-guide" where path.isEmpty:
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
        case .now:
            parts.host = "now"
        case .companion:
            parts.host = "companion"
        case .widgetGuide:
            parts.host = "widget-guide"
        }
        // URLComponents always produces a URL for these constant scheme/host values.
        return parts.url ?? URL(fileURLWithPath: "/")
    }
}
