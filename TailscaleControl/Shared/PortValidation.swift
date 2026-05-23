import Foundation

public struct PortNumber: Hashable, Codable, Comparable, Sendable, CustomStringConvertible {
    public let value: Int

    public init(_ value: Int) throws {
        guard (1...65_535).contains(value) else {
            throw UserFacingError.invalidDeclaration("Port must be between 1 and 65535.")
        }
        self.value = value
    }

    public init(text: String) throws {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Int(trimmed) else {
            throw UserFacingError.invalidDeclaration("Port must be a number.")
        }
        try self.init(value)
    }

    public var description: String { String(value) }

    public static func < (lhs: PortNumber, rhs: PortNumber) -> Bool {
        lhs.value < rhs.value
    }
}

public enum PortValidation {
    public static func hasDuplicate(protocol commandProtocol: ServeCommandProtocol, tailscalePort: PortNumber, in entries: [ServeEntry]) -> Bool {
        entries.contains { entry in
            entry.commandProtocol == commandProtocol && entry.tailscalePort == tailscalePort
        }
    }
}

