import Foundation

public protocol TailscaleServeServicing: Sendable {
    func loadStatus() async throws -> ServeStatus
    func perform(_ request: ServeActionRequest) async -> ServeActionResult
}

public struct TailscaleServeService: TailscaleServeServicing {
    public let runner: any CommandRunning
    public let executableURL: URL?

    public init(runner: any CommandRunning = TailscaleCommandRunner(), executableURL: URL? = TailscaleCommandRunner.resolveExecutable()) {
        self.runner = runner
        self.executableURL = executableURL
    }

    public func loadStatus() async throws -> ServeStatus {
        let result = try await run(arguments: ["serve", "status", "--json"])
        guard result.exitCode == 0 else {
            throw mapFailure(result)
        }
        guard !isTailscaleGUIFailure(result.standardOutput) else {
            throw mapFailure(result)
        }
        return TailscaleServeParser.parse(result.standardOutput)
    }

    public func perform(_ request: ServeActionRequest) async -> ServeActionResult {
        do {
            let result = try await run(arguments: try arguments(for: request))
            guard result.exitCode == 0 else {
                return ServeActionResult(request: request, outcome: .failure(mapFailure(result)))
            }
            return ServeActionResult(request: request, outcome: .success)
        } catch UserFacingError.timedOut {
            return ServeActionResult(request: request, outcome: .timedOut)
        } catch let error as UserFacingError {
            return ServeActionResult(request: request, outcome: .failure(error))
        } catch {
            return ServeActionResult(request: request, outcome: .failure(.unknown(Redaction.userMessage(from: error.localizedDescription, fallback: "The Tailscale action failed."))))
        }
    }

    public func arguments(for request: ServeActionRequest) throws -> [String] {
        switch (request.kind, request.commandProtocol) {
        case (.stop, .https):
            return ["serve", "--https=\(request.tailscalePort.value)", "off"]
        case (.stop, .tcp):
            return ["serve", "--tcp=\(request.tailscalePort.value)", "off"]
        case (.start, .https):
            guard let localServicePort = request.localServicePort else {
                throw UserFacingError.invalidDeclaration("A local service port is required.")
            }
            return ["serve", "--https=\(request.tailscalePort.value)", "--bg", "http://127.0.0.1:\(localServicePort.value)"]
        case (.start, .tcp):
            guard let localServicePort = request.localServicePort else {
                throw UserFacingError.invalidDeclaration("A local service port is required.")
            }
            return ["serve", "--tcp=\(request.tailscalePort.value)", "--bg", "tcp://127.0.0.1:\(localServicePort.value)"]
        }
    }

    private func run(arguments: [String]) async throws -> CommandResult {
        guard let executableURL else {
            throw UserFacingError.tailscaleMissing
        }
        return try await runner.run(executable: executableURL, arguments: arguments, timeoutSeconds: 10)
    }

    private func isTailscaleGUIFailure(_ output: String) -> Bool {
        let lower = output.lowercased()
        return lower.contains("tailscale gui failed to start") || lower.contains("tailscale.clierror")
    }

    private func mapFailure(_ result: CommandResult) -> UserFacingError {
        let raw = [result.standardError, result.standardOutput].joined(separator: "\n")
        let lower = raw.lowercased()
        if lower.contains("permission") || lower.contains("denied") || result.exitCode == 126 {
            return .permissionDenied(Redaction.userMessage(from: raw, fallback: "Tailscale denied permission for this action."))
        }
        if lower.contains("not logged in") || lower.contains("needs login") {
            return .notLoggedIn(Redaction.userMessage(from: raw, fallback: "Tailscale is not logged in."))
        }
        return .commandFailed(Redaction.userMessage(from: raw, fallback: "The Tailscale command failed."))
    }
}

