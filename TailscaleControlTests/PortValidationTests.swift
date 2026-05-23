import XCTest
@testable import TailscaleControl

final class PortValidationTests: XCTestCase {
    func testValidPortsParse() throws {
        XCTAssertEqual(try PortNumber(text: "1").value, 1)
        XCTAssertEqual(try PortNumber(text: "65535").value, 65_535)
        XCTAssertEqual(try PortNumber(text: " 443 ").description, "443")
    }

    func testInvalidPortsThrow() {
        XCTAssertThrowsError(try PortNumber(text: ""))
        XCTAssertThrowsError(try PortNumber(text: "abc"))
        XCTAssertThrowsError(try PortNumber(text: "0"))
        XCTAssertThrowsError(try PortNumber(text: "65536"))
    }

    func testDuplicateProtocolAndTailscalePortConflict() throws {
        let entry = ServeEntry(
            reportedProtocol: ReportedProtocol("https"),
            tailscalePort: try PortNumber(443),
            localServicePort: try PortNumber(3000),
            displayState: .running
        )

        XCTAssertTrue(PortValidation.hasDuplicate(protocol: .https, tailscalePort: try PortNumber(443), in: [entry]))
        XCTAssertFalse(PortValidation.hasDuplicate(protocol: .tcp, tailscalePort: try PortNumber(443), in: [entry]))
    }

    func testServiceDeclarationValidation() throws {
        let declaration = ServiceDeclaration(commandProtocol: .tcp, tailscalePortText: "9000", localServicePortText: "3000")
        let request = try declaration.validated(existingEntries: [])
        XCTAssertEqual(request.kind, .start)
        XCTAssertEqual(request.commandProtocol, .tcp)
        XCTAssertEqual(request.tailscalePort.value, 9000)
        XCTAssertEqual(request.localServicePort?.value, 3000)
    }

    func testServiceDeclarationRejectsDuplicateProtocolPort() throws {
        let entry = ServeEntry(
            reportedProtocol: ReportedProtocol("tcp"),
            tailscalePort: try PortNumber(9000),
            localServicePort: try PortNumber(3000),
            displayState: .running
        )
        let declaration = ServiceDeclaration(commandProtocol: .tcp, tailscalePortText: "9000", localServicePortText: "4000")
        XCTAssertThrowsError(try declaration.validated(existingEntries: [entry]))
    }

    func testServiceDeclarationAllowsLocalPortReuseWithDifferentProtocolPortPair() throws {
        let entry = ServeEntry(
            reportedProtocol: ReportedProtocol("https"),
            tailscalePort: try PortNumber(443),
            localServicePort: try PortNumber(3000),
            displayState: .running
        )
        let declaration = ServiceDeclaration(commandProtocol: .tcp, tailscalePortText: "9000", localServicePortText: "3000")
        XCTAssertNoThrow(try declaration.validated(existingEntries: [entry]))
    }
}

