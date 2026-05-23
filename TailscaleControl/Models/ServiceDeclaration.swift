import Foundation

public struct ServiceDeclaration: Equatable, Sendable {
    public var commandProtocol: ServeCommandProtocol
    public var tailscalePortText: String
    public var localServicePortText: String

    public init(commandProtocol: ServeCommandProtocol = .https, tailscalePortText: String = "", localServicePortText: String = "") {
        self.commandProtocol = commandProtocol
        self.tailscalePortText = tailscalePortText
        self.localServicePortText = localServicePortText
    }

    public func validated(existingEntries: [ServeEntry]) throws -> ServeActionRequest {
        let tailscalePort = try PortNumber(text: tailscalePortText)
        let localPort = try PortNumber(text: localServicePortText)
        if PortValidation.hasDuplicate(protocol: commandProtocol, tailscalePort: tailscalePort, in: existingEntries) {
            throw UserFacingError.invalidDeclaration("A service already uses \(commandProtocol.displayName) port \(tailscalePort).")
        }
        return ServeActionRequest(
            kind: .start,
            commandProtocol: commandProtocol,
            tailscalePort: tailscalePort,
            localServicePort: localPort,
            source: .serviceDeclaration
        )
    }
}

