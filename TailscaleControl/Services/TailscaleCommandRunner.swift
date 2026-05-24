import Foundation

public struct CommandResult: Equatable, Sendable {
    public let exitCode: Int32
    public let standardOutput: String
    public let standardError: String
}

public protocol CommandRunning: Sendable {
    func run(executable: URL, arguments: [String], timeoutSeconds: TimeInterval) async throws -> CommandResult
}

public struct TailscaleCommandRunner: CommandRunning {
    public init() {}

    public func run(executable: URL, arguments: [String], timeoutSeconds: TimeInterval = 10) async throws -> CommandResult {
        try await withThrowingTaskGroup(of: CommandResult.self) { group in
            group.addTask {
                try Self.runProcess(executable: executable, arguments: arguments)
            }
            group.addTask {
                try await Task.sleep(for: .seconds(timeoutSeconds))
                throw UserFacingError.timedOut
            }

            guard let result = try await group.next() else {
                throw UserFacingError.unknown("The command did not return a result.")
            }
            group.cancelAll()
            return result
        }
    }

    private static func runProcess(executable: URL, arguments: [String]) throws -> CommandResult {
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.environment = processEnvironment()

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe

        do {
            try process.run()
        } catch CocoaError.fileNoSuchFile {
            throw UserFacingError.tailscaleMissing
        } catch CocoaError.fileReadNoPermission {
            throw UserFacingError.permissionDenied("macOS denied permission to run Tailscale.")
        } catch {
            throw UserFacingError.unknown(Redaction.userMessage(from: error.localizedDescription, fallback: "Could not run Tailscale."))
        }

        process.waitUntilExit()

        let output = String(data: outputPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let errorOutput = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""

        return CommandResult(
            exitCode: process.terminationStatus,
            standardOutput: output,
            standardError: errorOutput
        )
    }

    static func processEnvironment(from environment: [String: String] = ProcessInfo.processInfo.environment) -> [String: String] {
        var prepared = environment
        if prepared["TERM"]?.isEmpty ?? true {
            prepared["TERM"] = "xterm-256color"
        }
        return prepared
    }

    public static func resolveExecutable(fileManager: FileManager = .default, environmentPath: String? = ProcessInfo.processInfo.environment["PATH"]) -> URL? {
        let candidates = [
            "/opt/homebrew/bin/tailscale",
            "/usr/local/bin/tailscale",
            "/Applications/Tailscale.app/Contents/MacOS/Tailscale"
        ]

        for candidate in candidates where fileManager.isExecutableFile(atPath: candidate) {
            return URL(fileURLWithPath: candidate)
        }

        #if DEBUG
        if let environmentPath {
            for directory in environmentPath.split(separator: ":") {
                let path = "\(directory)/tailscale"
                if fileManager.isExecutableFile(atPath: path) {
                    return URL(fileURLWithPath: path)
                }
            }
        }
        #endif

        return nil
    }
}

