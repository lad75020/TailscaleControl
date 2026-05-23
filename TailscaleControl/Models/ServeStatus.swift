import Foundation

public enum RefreshState: Equatable, Sendable {
    case idle
    case loading
    case failed(UserFacingError)
}

public struct ServeStatus: Equatable, Sendable {
    public var entries: [ServeEntry]
    public var lastSuccessfulRefresh: Date?
    public var refreshState: RefreshState
    public var lastError: UserFacingError?

    public init(
        entries: [ServeEntry] = [],
        lastSuccessfulRefresh: Date? = nil,
        refreshState: RefreshState = .idle,
        lastError: UserFacingError? = nil
    ) {
        self.entries = entries
        self.lastSuccessfulRefresh = lastSuccessfulRefresh
        self.refreshState = refreshState
        self.lastError = lastError
    }
}

