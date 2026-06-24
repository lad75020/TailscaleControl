import Foundation
import Combine

@MainActor
public protocol ServeEntryPersisting: AnyObject {
    func loadEntries() -> [ServeEntry]
    func saveEntries(_ entries: [ServeEntry])
}

@MainActor
public final class UserDefaultsServeEntryStore: ServeEntryPersisting {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = "tailscaleServe.persistedEntries") {
        self.defaults = defaults
        self.key = key
    }

    public func loadEntries() -> [ServeEntry] {
        guard let data = defaults.data(forKey: key),
              let entries = try? JSONDecoder().decode([ServeEntry].self, from: data)
        else { return [] }
        return entries
    }

    public func saveEntries(_ entries: [ServeEntry]) {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        defaults.set(data, forKey: key)
    }
}

@MainActor
public final class ServeControlViewModel: ObservableObject {
    @Published public var status = ServeStatus()
    @Published public var declaration = ServiceDeclaration()
    @Published public var isDeclarationPresented = false

    private let service: any TailscaleServeServicing
    private let persistence: any ServeEntryPersisting
    private var refreshTask: Task<Void, Never>?

    public init(
        service: any TailscaleServeServicing = TailscaleServeService(),
        persistence: any ServeEntryPersisting = UserDefaultsServeEntryStore()
    ) {
        self.service = service
        self.persistence = persistence
    }

    public func loadInitialStatus() {
        refresh()
    }

    public func refresh() {
        refreshTask?.cancel()
        status.refreshState = .loading
        refreshTask = Task { [weak self] in
            guard let self else { return }
            do {
                let loaded = try await service.loadStatus()
                guard !Task.isCancelled else { return }
                self.status = self.mergedStatus(with: loaded)
            } catch let error as UserFacingError {
                guard !Task.isCancelled else { return }
                self.status.refreshState = .failed(error)
                self.status.lastError = error
            } catch {
                guard !Task.isCancelled else { return }
                let userError = UserFacingError.unknown(error.localizedDescription)
                self.status.refreshState = .failed(userError)
                self.status.lastError = userError
            }
        }
    }

    public func showDeclaration() {
        declaration = ServiceDeclaration()
        isDeclarationPresented = true
    }

    public func startDeclaration() {
        do {
            let request = try declaration.validated(existingEntries: status.entries)
            Task { await perform(request, entryID: nil) }
        } catch let error as UserFacingError {
            status.lastError = error
        } catch {
            status.lastError = .unknown(error.localizedDescription)
        }
    }

    public func start(_ entry: ServeEntry) {
        guard entry.canStart,
              let commandProtocol = entry.commandProtocol,
              let tailscalePort = entry.tailscalePort,
              let localServicePort = entry.localServicePort
        else { return }

        let request = ServeActionRequest(
            kind: .start,
            commandProtocol: commandProtocol,
            tailscalePort: tailscalePort,
            localServicePort: localServicePort,
            source: .existingEntry
        )
        Task { await perform(request, entryID: entry.id) }
    }

    public func stop(_ entry: ServeEntry) {
        guard entry.canStop,
              let commandProtocol = entry.commandProtocol,
              let tailscalePort = entry.tailscalePort
        else { return }

        let request = ServeActionRequest(
            kind: .stop,
            commandProtocol: commandProtocol,
            tailscalePort: tailscalePort,
            localServicePort: nil,
            source: .existingEntry
        )
        Task { await perform(request, entryID: entry.id) }
    }

    public func delete(_ entry: ServeEntry) {
        guard entry.canDelete else { return }
        status.entries.removeAll { $0.stableKey == entry.stableKey }
        savePersistedEntries(status.entries)
    }

    private func perform(_ request: ServeActionRequest, entryID: String?) async {
        updateEntry(entryID, actionState: request.kind == .start ? .starting : .stopping)
        let result = await service.perform(request)

        switch result.outcome {
        case .success:
            if request.source == .serviceDeclaration {
                persistDeclaredService(from: request)
            }
            isDeclarationPresented = false
            updateEntry(entryID, actionState: .refreshing)
            refresh()
        case .timedOut:
            let error = UserFacingError.timedOut
            status.lastError = error
            updateEntry(entryID, actionState: .failed(error.message))
        case .failure(let error):
            status.lastError = error
            updateEntry(entryID, actionState: .failed(error.message))
        }
    }

    private func updateEntry(_ id: String?, actionState: ServeRowActionState) {
        guard let id, let index = status.entries.firstIndex(where: { $0.id == id }) else { return }
        status.entries[index].actionState = actionState
    }

    private func mergedStatus(with loaded: ServeStatus) -> ServeStatus {
        let loadedEntries = loaded.entries.map { entry in
            normalized(entry, displayState: entry.displayState)
        }
        let persisted = persistence.loadEntries().map { entry in
            normalized(entry, displayState: .off)
        }
        let filteredPersisted = persisted.filter { persistedEntry in
            !loadedEntries.contains { loadedEntry in
                entriesRepresentSameEndpoint(persistedEntry, loadedEntry)
            }
        }
        var entriesByKey = Dictionary(uniqueKeysWithValues: filteredPersisted.map { ($0.stableKey, $0) })

        for runningEntry in loadedEntries {
            entriesByKey[runningEntry.stableKey] = runningEntry
        }

        let entries = entriesByKey.values.sorted { lhs, rhs in
            let lhsPort = lhs.tailscalePort?.value ?? Int.max
            let rhsPort = rhs.tailscalePort?.value ?? Int.max
            if lhsPort != rhsPort { return lhsPort < rhsPort }
            return lhs.stableKey < rhs.stableKey
        }
        savePersistedEntries(entries)
        return ServeStatus(
            entries: entries,
            lastSuccessfulRefresh: loaded.lastSuccessfulRefresh,
            refreshState: loaded.refreshState,
            lastError: loaded.lastError
        )
    }

    private func savePersistedEntries(_ entries: [ServeEntry]) {
        persistence.saveEntries(entries.map { normalized($0, displayState: $0.displayState) })
    }

    private func entriesRepresentSameEndpoint(_ lhs: ServeEntry, _ rhs: ServeEntry) -> Bool {
        lhs.commandProtocol == rhs.commandProtocol &&
            lhs.tailscalePort == rhs.tailscalePort &&
            lhs.localServicePort == rhs.localServicePort
    }

    private func persistDeclaredService(from request: ServeActionRequest) {
        guard request.kind == .start, let localPort = request.localServicePort else { return }
        let entry = ServeEntry(
            reportedProtocol: ReportedProtocol(request.commandProtocol.rawValue),
            tailscalePort: request.tailscalePort,
            localServicePort: localPort,
            displayState: .running,
            sourceLine: "\(request.commandProtocol.rawValue) \(request.tailscalePort) -> localhost:\(localPort)"
        )

        var entries = persistence.loadEntries()
        entries.removeAll { $0.stableKey == entry.stableKey }
        entries.append(entry)
        savePersistedEntries(entries.sorted { lhs, rhs in
            let lhsPort = lhs.tailscalePort?.value ?? Int.max
            let rhsPort = rhs.tailscalePort?.value ?? Int.max
            if lhsPort != rhsPort { return lhsPort < rhsPort }
            return lhs.stableKey < rhs.stableKey
        })
    }

    private func normalized(_ entry: ServeEntry, displayState: ServeDisplayState) -> ServeEntry {
        ServeEntry(
            id: entry.stableKey,
            reportedProtocol: entry.reportedProtocol,
            tailscalePort: entry.tailscalePort,
            localServicePort: entry.localServicePort,
            displayState: displayState,
            actionState: .idle,
            validationIssue: entry.validationIssue,
            sourceLine: entry.sourceLine
        )
    }
}
