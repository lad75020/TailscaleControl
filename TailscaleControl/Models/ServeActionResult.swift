import Foundation

public enum ServeActionKind: String, Codable, Sendable {
    case start
    case stop
}

public enum ServeActionSource: String, Codable, Sendable {
    case existingEntry
    case serviceDeclaration
}

public struct ServeActionRequest: Equatable, Sendable {
    public let kind: ServeActionKind
    public let commandProtocol: ServeCommandProtocol
    public let tailscalePort: PortNumber
    public let localServicePort: PortNumber?
    public let source: ServeActionSource

    public init(
        kind: ServeActionKind,
        commandProtocol: ServeCommandProtocol,
        tailscalePort: PortNumber,
        localServicePort: PortNumber?,
        source: ServeActionSource
    ) {
        self.kind = kind
        self.commandProtocol = commandProtocol
        self.tailscalePort = tailscalePort
        self.localServicePort = localServicePort
        self.source = source
    }
}

public enum ServeActionOutcome: Equatable, Sendable {
    case success
    case failure(UserFacingError)
    case timedOut
}

public struct ServeActionResult: Equatable, Sendable {
    public let request: ServeActionRequest
    public let outcome: ServeActionOutcome
    public let shouldRefreshStatus: Bool

    public init(request: ServeActionRequest, outcome: ServeActionOutcome) {
        self.request = request
        self.outcome = outcome
        self.shouldRefreshStatus = outcome == .success
    }
}

