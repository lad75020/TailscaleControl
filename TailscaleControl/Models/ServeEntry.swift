import Foundation

public struct ReportedProtocol: Hashable, Codable, Sendable, CustomStringConvertible {
    public let rawValue: String

    public init(_ rawValue: String) {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        self.rawValue = trimmed.isEmpty ? "unknown" : trimmed
    }

    public var description: String { rawValue.uppercased() }
}

public enum ServeCommandProtocol: String, CaseIterable, Codable, Sendable {
    case https
    case tcp

    public init?(reportedProtocol: ReportedProtocol) {
        switch reportedProtocol.rawValue.lowercased() {
        case "https":
            self = .https
        case "tcp":
            self = .tcp
        default:
            return nil
        }
    }

    public var displayName: String { rawValue.uppercased() }
}

public enum ServeDisplayState: String, Codable, Sendable {
    case running
    case off
    case malformed
    case unsupported
}

public enum ServeRowActionState: Hashable, Codable, Sendable {
    case idle
    case starting
    case stopping
    case refreshing
    case failed(String)
}

public struct ServeEntry: Identifiable, Hashable, Codable, Sendable {
    public let id: String
    public var reportedProtocol: ReportedProtocol
    public var commandProtocol: ServeCommandProtocol?
    public var tailscalePort: PortNumber?
    public var localServicePort: PortNumber?
    public var displayState: ServeDisplayState
    public var actionState: ServeRowActionState
    public var validationIssue: String?
    public var sourceLine: String

    public init(
        id: String? = nil,
        reportedProtocol: ReportedProtocol,
        tailscalePort: PortNumber?,
        localServicePort: PortNumber?,
        displayState: ServeDisplayState,
        actionState: ServeRowActionState = .idle,
        validationIssue: String? = nil,
        sourceLine: String = ""
    ) {
        self.reportedProtocol = reportedProtocol
        self.commandProtocol = ServeCommandProtocol(reportedProtocol: reportedProtocol)
        self.tailscalePort = tailscalePort
        self.localServicePort = localServicePort
        self.displayState = displayState
        self.actionState = actionState
        self.validationIssue = validationIssue
        self.sourceLine = sourceLine
        self.id = id ?? [
            reportedProtocol.rawValue.lowercased(),
            tailscalePort?.description ?? "missing",
            localServicePort?.description ?? "missing"
        ].joined(separator: ":")
    }

    public var canStart: Bool {
        guard commandProtocol != nil, tailscalePort != nil, localServicePort != nil else { return false }
        guard actionState == .idle else { return false }
        return displayState == .off
    }

    public var canStop: Bool {
        guard commandProtocol != nil, tailscalePort != nil else { return false }
        guard actionState == .idle else { return false }
        return displayState == .running
    }

    public var canDelete: Bool {
        guard actionState == .idle else { return false }
        return displayState != .running
    }

    public var stableKey: String {
        [
            reportedProtocol.rawValue.lowercased(),
            tailscalePort?.description ?? "missing",
            localServicePort?.description ?? "missing"
        ].joined(separator: ":")
    }
}
