import XCTest
@testable import TailscaleControl

final class CommandBuilderTests: XCTestCase {
    private let service = TailscaleServeService(runner: MockRunner(), executableURL: URL(fileURLWithPath: "/bin/echo"))

    func testHTTPSStopArguments() throws {
        let request = ServeActionRequest(kind: .stop, commandProtocol: .https, tailscalePort: try PortNumber(443), localServicePort: nil, source: .existingEntry)
        XCTAssertEqual(try service.arguments(for: request), ["serve", "--https=443", "off"])
    }

    func testHTTPSStartArguments() throws {
        let request = ServeActionRequest(kind: .start, commandProtocol: .https, tailscalePort: try PortNumber(443), localServicePort: try PortNumber(3000), source: .serviceDeclaration)
        XCTAssertEqual(try service.arguments(for: request), ["serve", "--https=443", "--bg", "http://127.0.0.1:3000"])
    }

    func testTCPStopArguments() throws {
        let request = ServeActionRequest(kind: .stop, commandProtocol: .tcp, tailscalePort: try PortNumber(9000), localServicePort: nil, source: .existingEntry)
        XCTAssertEqual(try service.arguments(for: request), ["serve", "--tcp=9000", "off"])
    }

    func testTCPStartArguments() throws {
        let request = ServeActionRequest(kind: .start, commandProtocol: .tcp, tailscalePort: try PortNumber(9000), localServicePort: try PortNumber(3000), source: .existingEntry)
        XCTAssertEqual(try service.arguments(for: request), ["serve", "--tcp=9000", "--bg", "tcp://127.0.0.1:3000"])
    }

    func testStartRejectsMissingLocalPort() throws {
        let request = ServeActionRequest(kind: .start, commandProtocol: .https, tailscalePort: try PortNumber(443), localServicePort: nil, source: .existingEntry)
        XCTAssertThrowsError(try service.arguments(for: request))
    }

    func testUnsupportedReportedProtocolHasNoCommandCapability() {
        let entry = ServeEntry(
            reportedProtocol: ReportedProtocol("websocket"),
            tailscalePort: try? PortNumber(8443),
            localServicePort: try? PortNumber(3000),
            displayState: .unsupported
        )
        XCTAssertNil(entry.commandProtocol)
        XCTAssertFalse(entry.canStart)
        XCTAssertFalse(entry.canStop)
    }

    func testRedactionRemovesSensitiveValues() {
        let raw = "token=abc123 /Users/example/secret tskey-client-abc"
        let sanitized = Redaction.sanitize(raw)
        XCTAssertFalse(sanitized.contains("abc123"))
        XCTAssertFalse(sanitized.contains("/Users/example/secret"))
        XCTAssertFalse(sanitized.contains("tskey-client-abc"))
    }

    func testMissingExecutableMapsToTailscaleMissing() async {
        let service = TailscaleServeService(runner: MockRunner(), executableURL: nil)
        do {
            _ = try await service.loadStatus()
            XCTFail("Expected missing Tailscale error")
        } catch UserFacingError.tailscaleMissing {
            XCTAssertTrue(true)
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testLoadStatusRunsJSONStatusCommand() async throws {
        let runner = CapturingRunner(result: CommandResult(exitCode: 0, standardOutput: "{}", standardError: ""))
        let service = TailscaleServeService(runner: runner, executableURL: URL(fileURLWithPath: "/bin/echo"))

        _ = try await service.loadStatus()

        XCTAssertEqual(runner.arguments, ["serve", "status", "--json"])
    }

    func testRunnerAddsTerminalEnvironmentForGuiLaunchedApp() {
        let environment = TailscaleCommandRunner.processEnvironment(from: [
            "HOME": "/Users/laurent",
            "PATH": "/usr/bin:/bin:/usr/sbin:/sbin"
        ])

        XCTAssertEqual(environment["TERM"], "xterm-256color")
        XCTAssertEqual(environment["HOME"], "/Users/laurent")
    }

    func testLoadStatusRejectsGuiFailureTextEvenWhenExitCodeIsZero() async {
        let service = TailscaleServeService(
            runner: MockRunner(result: CommandResult(exitCode: 0, standardOutput: "The Tailscale GUI failed to start: The operation couldn’t be completed. (Tailscale.CLIError error 3.)", standardError: "")),
            executableURL: URL(fileURLWithPath: "/bin/echo")
        )

        do {
            _ = try await service.loadStatus()
            XCTFail("Expected Tailscale GUI failure text to be treated as a command failure")
        } catch let error as UserFacingError {
            XCTAssertEqual(error.category, "commandFailed")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testPermissionDeniedMapsToUserFacingError() async {
        let service = TailscaleServeService(
            runner: MockRunner(result: CommandResult(exitCode: 126, standardOutput: "", standardError: "permission denied token=secret")),
            executableURL: URL(fileURLWithPath: "/bin/echo")
        )
        let request = ServeActionRequest(kind: .stop, commandProtocol: .https, tailscalePort: try! PortNumber(443), localServicePort: nil, source: .existingEntry)
        let result = await service.perform(request)
        if case .failure(let error) = result.outcome {
            XCTAssertEqual(error.category, "permissionDenied")
            XCTAssertFalse(error.message.contains("secret"))
        } else {
            XCTFail("Expected failure")
        }
    }
}

private struct MockRunner: CommandRunning {
    var result = CommandResult(exitCode: 0, standardOutput: "", standardError: "")

    func run(executable: URL, arguments: [String], timeoutSeconds: TimeInterval) async throws -> CommandResult {
        result
    }
}

private final class CapturingRunner: CommandRunning, @unchecked Sendable {
    let result: CommandResult
    private(set) var arguments: [String] = []

    init(result: CommandResult) {
        self.result = result
    }

    func run(executable: URL, arguments: [String], timeoutSeconds: TimeInterval) async throws -> CommandResult {
        self.arguments = arguments
        return result
    }
}

