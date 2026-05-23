import Foundation

public enum UserFacingError: Error, Equatable, Sendable, Identifiable {
    case tailscaleMissing
    case notLoggedIn(String)
    case permissionDenied(String)
    case commandFailed(String)
    case timedOut
    case invalidDeclaration(String)
    case parseIssue(String)
    case unknown(String)

    public var id: String { message }

    public var category: String {
        switch self {
        case .tailscaleMissing: "tailscaleMissing"
        case .notLoggedIn: "notLoggedIn"
        case .permissionDenied: "permissionDenied"
        case .commandFailed: "commandFailed"
        case .timedOut: "timedOut"
        case .invalidDeclaration: "invalidDeclaration"
        case .parseIssue: "parseIssue"
        case .unknown: "unknown"
        }
    }

    public var message: String {
        switch self {
        case .tailscaleMissing:
            "Tailscale could not be found. Install Tailscale or make the command available."
        case .notLoggedIn(let detail):
            detail.isEmpty ? "Tailscale is not logged in." : detail
        case .permissionDenied(let detail):
            detail.isEmpty ? "Tailscale denied permission for this action." : detail
        case .commandFailed(let detail):
            detail.isEmpty ? "The Tailscale command failed." : detail
        case .timedOut:
            "Tailscale did not respond before the timeout."
        case .invalidDeclaration(let detail):
            detail
        case .parseIssue(let detail):
            detail
        case .unknown(let detail):
            detail.isEmpty ? "An unexpected error occurred." : detail
        }
    }
}

