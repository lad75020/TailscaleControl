import XCTest
@testable import TailscaleControl

@MainActor
final class ServeControlStateTests: XCTestCase {
    func testInitialLoadSuccessUpdatesStatus() async throws {
        let service = StubServeService(status: ServeStatus(entries: [
            ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(443), localServicePort: try PortNumber(3000), displayState: .running)
        ]))
        let viewModel = ServeControlViewModel(service: service, persistence: InMemoryServeEntryStore())
        viewModel.loadInitialStatus()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(viewModel.status.entries.count, 1)
    }

    func testMenuOpenRefreshesAfterPreviousEmptyRefresh() async throws {
        let service = StubServeService(status: ServeStatus(entries: [
            ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(9116), localServicePort: try PortNumber(9116), displayState: .running)
        ]))
        let viewModel = ServeControlViewModel(service: service, persistence: InMemoryServeEntryStore())
        viewModel.status = ServeStatus(entries: [], lastSuccessfulRefresh: Date())

        viewModel.loadInitialStatus()

        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(viewModel.status.entries.count, 1)
        XCTAssertEqual(viewModel.status.entries.first?.tailscalePort?.value, 9116)
    }

    func testRefreshFailurePreservesLastKnownStatus() async throws {
        let initialEntry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(443), localServicePort: try PortNumber(3000), displayState: .running)
        let service = StubServeService(error: .permissionDenied("Denied"))
        let viewModel = ServeControlViewModel(service: service, persistence: InMemoryServeEntryStore())
        viewModel.status = ServeStatus(entries: [initialEntry], lastSuccessfulRefresh: Date())
        viewModel.refresh()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(viewModel.status.entries, [initialEntry])
        XCTAssertEqual(viewModel.status.lastError?.category, "permissionDenied")
    }

    func testRefreshKeepsPersistedDisabledEntryWhenMissingFromLiveStatus() async throws {
        let disabledEntry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(9116), localServicePort: try PortNumber(9116), displayState: .off)
        let store = InMemoryServeEntryStore(entries: [disabledEntry])
        let viewModel = ServeControlViewModel(service: StubServeService(status: ServeStatus(entries: [])), persistence: store)

        viewModel.refresh()

        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(viewModel.status.entries.count, 1)
        XCTAssertEqual(viewModel.status.entries.first?.tailscalePort?.value, 9116)
        XCTAssertEqual(viewModel.status.entries.first?.displayState, .off)
        XCTAssertTrue(viewModel.status.entries.first?.canStart == true)
    }

    func testRefreshPersistsRunningEntriesFromLiveStatus() async throws {
        let runningEntry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(443), localServicePort: try PortNumber(18789), displayState: .running)
        let store = InMemoryServeEntryStore()
        let viewModel = ServeControlViewModel(service: StubServeService(status: ServeStatus(entries: [runningEntry])), persistence: store)

        viewModel.refresh()

        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(store.entries.map(\.tailscalePort?.value), [443])
        XCTAssertEqual(store.entries.first?.displayState, .running)
    }

    func testRefreshReplacesPersistedEntryWhenLocalTargetChanges() async throws {
        let staleEntry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(443), localServicePort: try PortNumber(18789), displayState: .running)
        let updatedEntry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(443), localServicePort: try PortNumber(19000), displayState: .running)
        let store = InMemoryServeEntryStore(entries: [staleEntry])
        let viewModel = ServeControlViewModel(service: StubServeService(status: ServeStatus(entries: [updatedEntry])), persistence: store)

        viewModel.refresh()

        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(viewModel.status.entries.count, 1)
        XCTAssertEqual(viewModel.status.entries.first?.localServicePort?.value, 19000)
        XCTAssertEqual(viewModel.status.entries.first?.displayState, .running)
        XCTAssertEqual(store.entries.map(\.localServicePort?.value), [19000])
    }

    func testSuccessfulStopKeepsEntryAsDisabledAndPersisted() async throws {
        let entry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(9119), localServicePort: try PortNumber(9120), displayState: .running)
        let request = ServeActionRequest(kind: .stop, commandProtocol: .https, tailscalePort: try PortNumber(9119), localServicePort: nil, source: .existingEntry)
        let store = InMemoryServeEntryStore(entries: [entry])
        let service = StubServeService(status: ServeStatus(entries: []), actionResult: ServeActionResult(request: request, outcome: .success))
        let viewModel = ServeControlViewModel(service: service, persistence: store)
        viewModel.status = ServeStatus(entries: [entry], lastSuccessfulRefresh: Date())

        viewModel.stop(entry)

        try await Task.sleep(for: .milliseconds(120))
        XCTAssertEqual(viewModel.status.entries.count, 1)
        XCTAssertEqual(viewModel.status.entries.first?.displayState, .off)
        XCTAssertTrue(viewModel.status.entries.first?.canStart == true)
        XCTAssertEqual(store.entries.first?.displayState, .off)
    }

    func testDeleteDisabledEntryRemovesItFromWindowAndPersistence() throws {
        let entry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(8648), localServicePort: try PortNumber(8648), displayState: .off)
        let store = InMemoryServeEntryStore(entries: [entry])
        let viewModel = ServeControlViewModel(service: StubServeService(), persistence: store)
        viewModel.status = ServeStatus(entries: [entry], lastSuccessfulRefresh: Date())

        viewModel.delete(entry)

        XCTAssertTrue(viewModel.status.entries.isEmpty)
        XCTAssertTrue(store.entries.isEmpty)
    }

    func testDeleteRunningEntryDoesNothing() throws {
        let entry = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: try PortNumber(8648), localServicePort: try PortNumber(8648), displayState: .running)
        let store = InMemoryServeEntryStore(entries: [entry])
        let viewModel = ServeControlViewModel(service: StubServeService(), persistence: store)
        viewModel.status = ServeStatus(entries: [entry], lastSuccessfulRefresh: Date())

        viewModel.delete(entry)

        XCTAssertEqual(viewModel.status.entries, [entry])
        XCTAssertEqual(store.entries, [entry])
    }

    func testRunningRowEnablesStopOnly() throws {
        let entry = ServeEntry(reportedProtocol: ReportedProtocol("tcp"), tailscalePort: try PortNumber(9000), localServicePort: try PortNumber(3000), displayState: .running)
        XCTAssertFalse(entry.canStart)
        XCTAssertTrue(entry.canStop)
        XCTAssertFalse(entry.canDelete)
    }

    func testOffRowEnablesStartOnly() throws {
        let entry = ServeEntry(reportedProtocol: ReportedProtocol("tcp"), tailscalePort: try PortNumber(9000), localServicePort: try PortNumber(3000), displayState: .off)
        XCTAssertTrue(entry.canStart)
        XCTAssertFalse(entry.canStop)
        XCTAssertTrue(entry.canDelete)
    }

    func testMalformedAndUnsupportedRowsDisableActions() throws {
        let malformed = ServeEntry(reportedProtocol: ReportedProtocol("https"), tailscalePort: nil, localServicePort: nil, displayState: .malformed)
        let unsupported = ServeEntry(reportedProtocol: ReportedProtocol("websocket"), tailscalePort: try PortNumber(8443), localServicePort: try PortNumber(3000), displayState: .unsupported)
        XCTAssertFalse(malformed.canStart)
        XCTAssertFalse(malformed.canStop)
        XCTAssertFalse(unsupported.canStart)
        XCTAssertFalse(unsupported.canStop)
    }

    func testSuccessfulDeclarationStartRefreshesStatus() async throws {
        let request = ServeActionRequest(kind: .start, commandProtocol: .https, tailscalePort: try PortNumber(443), localServicePort: try PortNumber(3000), source: .serviceDeclaration)
        let service = StubServeService(status: ServeStatus(entries: []), actionResult: ServeActionResult(request: request, outcome: .success))
        let viewModel = ServeControlViewModel(service: service, persistence: InMemoryServeEntryStore())
        viewModel.declaration = ServiceDeclaration(commandProtocol: .https, tailscalePortText: "443", localServicePortText: "3000")
        viewModel.startDeclaration()
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertNil(viewModel.status.lastError)
    }

    func testSuccessfulDeclarationStartPersistsEnteredServiceBeforeRefresh() async throws {
        let request = ServeActionRequest(kind: .start, commandProtocol: .tcp, tailscalePort: try PortNumber(9312), localServicePort: try PortNumber(9312), source: .serviceDeclaration)
        let store = InMemoryServeEntryStore()
        let service = StubServeService(status: ServeStatus(entries: []), actionResult: ServeActionResult(request: request, outcome: .success))
        let viewModel = ServeControlViewModel(service: service, persistence: store)
        viewModel.isDeclarationPresented = true
        viewModel.declaration = ServiceDeclaration(commandProtocol: .tcp, tailscalePortText: "9312", localServicePortText: "9312")

        viewModel.startDeclaration()

        try await Task.sleep(for: .milliseconds(120))
        XCTAssertFalse(viewModel.isDeclarationPresented)
        XCTAssertEqual(store.entries.count, 1)
        XCTAssertEqual(store.entries.first?.commandProtocol, .tcp)
        XCTAssertEqual(store.entries.first?.tailscalePort?.value, 9312)
        XCTAssertEqual(store.entries.first?.localServicePort?.value, 9312)
        XCTAssertEqual(viewModel.status.entries.first?.tailscalePort?.value, 9312)
    }

    func testFailedDeclarationStartKeepsError() async throws {
        let request = ServeActionRequest(kind: .start, commandProtocol: .https, tailscalePort: try PortNumber(443), localServicePort: try PortNumber(3000), source: .serviceDeclaration)
        let service = StubServeService(actionResult: ServeActionResult(request: request, outcome: .failure(.commandFailed("failed"))))
        let viewModel = ServeControlViewModel(service: service, persistence: InMemoryServeEntryStore())
        viewModel.declaration = ServiceDeclaration(commandProtocol: .https, tailscalePortText: "443", localServicePortText: "3000")
        viewModel.startDeclaration()
        try await Task.sleep(for: .milliseconds(50))
        XCTAssertEqual(viewModel.status.lastError?.category, "commandFailed")
    }
}

private final class InMemoryServeEntryStore: ServeEntryPersisting, @unchecked Sendable {
    var entries: [ServeEntry]

    init(entries: [ServeEntry] = []) {
        self.entries = entries
    }

    func loadEntries() -> [ServeEntry] {
        entries
    }

    func saveEntries(_ entries: [ServeEntry]) {
        self.entries = entries
    }
}

private struct StubServeService: TailscaleServeServicing {
    var status: ServeStatus = ServeStatus()
    var error: UserFacingError?
    var actionResult: ServeActionResult?

    func loadStatus() async throws -> ServeStatus {
        if let error { throw error }
        return status
    }

    func perform(_ request: ServeActionRequest) async -> ServeActionResult {
        actionResult ?? ServeActionResult(request: request, outcome: .success)
    }
}

