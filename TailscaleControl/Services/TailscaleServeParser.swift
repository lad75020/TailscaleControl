import Foundation

public enum TailscaleServeParser {
    public static func parse(_ output: String, now: Date = Date()) -> ServeStatus {
        if let status = decodeJSON(output, now: now) {
            return status
        }

        let rows = output
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard !rows.isEmpty else {
            return ServeStatus(entries: [], lastSuccessfulRefresh: now)
        }

        let entries = groupedRows(rows).compactMap { group in
            parseLine(group.joined(separator: " "))
        }
        return ServeStatus(entries: entries, lastSuccessfulRefresh: now)
    }

    private static func groupedRows(_ rows: [String]) -> [[String]] {
        var groups: [[String]] = []
        var current: [String] = []

        for row in rows {
            let isContinuation = row.hasPrefix("|--") || row.hasPrefix("├") || row.hasPrefix("└")
            if !isContinuation, !current.isEmpty {
                groups.append(current)
                current = []
            }
            current.append(row)
        }

        if !current.isEmpty {
            groups.append(current)
        }
        return groups
    }

    private static func decodeJSON(_ output: String, now: Date) -> ServeStatus? {
        let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("{") else { return nil }
        guard let data = trimmed.data(using: .utf8),
              let payload = try? JSONDecoder().decode(JSONServeStatus.self, from: data)
        else { return nil }

        let entries = payload.web.compactMap { host, webEntry -> ServeEntry? in
            guard let tailscalePort = extractTailscalePort(fromWebHost: host),
                  let proxy = webEntry.primaryProxy,
                  let localPort = extractLocalPort(fromProxy: proxy)
            else { return nil }

            let protocolName = payload.tcp[String(tailscalePort.value)]?.https == true ? "https" : "https"
            return ServeEntry(
                reportedProtocol: ReportedProtocol(protocolName),
                tailscalePort: tailscalePort,
                localServicePort: localPort,
                displayState: .running,
                sourceLine: "\(host) -> \(proxy)"
            )
        }
        .sorted { first, second in
            (first.tailscalePort?.value ?? Int.max) < (second.tailscalePort?.value ?? Int.max)
        }

        return ServeStatus(entries: entries, lastSuccessfulRefresh: now)
    }

    private static func extractTailscalePort(fromWebHost host: String) -> PortNumber? {
        if let separator = host.lastIndex(of: ":") {
            let portText = String(host[host.index(after: separator)...])
            if let port = try? PortNumber(text: portText) {
                return port
            }
        }
        return try? PortNumber(443)
    }

    private static func extractLocalPort(fromProxy proxy: String) -> PortNumber? {
        if let url = URL(string: proxy), let port = url.port {
            return try? PortNumber(port)
        }
        return extractLocalPort(from: proxy)
    }

    private static func parseLine(_ line: String) -> ServeEntry? {
        let lineLower = line.lowercased()
        if !lineLower.contains("serve") && !lineLower.contains("https") && !lineLower.contains("tcp") && !lineLower.contains("127.0.0.1") && !lineLower.contains("localhost") {
            return nil
        }

        let reportedProtocol = ReportedProtocol(extractReportedProtocol(from: line))
        let tailscalePort = extractTailscalePort(from: line, protocol: reportedProtocol)
        let localPort = extractLocalPort(from: line)
        let commandProtocol = ServeCommandProtocol(reportedProtocol: reportedProtocol)

        let state: ServeDisplayState
        if tailscalePort == nil || localPort == nil {
            state = .malformed
        } else if commandProtocol == nil {
            state = .unsupported
        } else if lineLower.contains(" off") || lineLower.hasSuffix("off") || lineLower.contains("inactive") || lineLower.contains("stopped") {
            state = .off
        } else {
            state = .running
        }

        let issue: String?
        if state == .malformed {
            issue = "Missing or invalid port information."
        } else if state == .unsupported {
            issue = "Protocol is display-only in this version."
        } else {
            issue = nil
        }
        return ServeEntry(
            reportedProtocol: reportedProtocol,
            tailscalePort: tailscalePort,
            localServicePort: localPort,
            displayState: state,
            validationIssue: issue,
            sourceLine: line
        )
    }

    private static func extractReportedProtocol(from line: String) -> String {
        if let match = firstMatch(in: line, pattern: #"(?i)\b(https|tcp)://"#, capture: 1) {
            return match
        }
        if let match = firstMatch(in: line, pattern: #"(?i)--(https|tcp)="#, capture: 1) {
            return match
        }
        if let match = firstMatch(in: line, pattern: #"(?i)^\s*([A-Za-z][A-Za-z0-9+.-]*)\b"#, capture: 1) {
            return match
        }
        return "unknown"
    }

    private static func extractTailscalePort(from line: String, protocol reportedProtocol: ReportedProtocol) -> PortNumber? {
        if let match = firstMatch(in: line, pattern: #"(?i)--(?:https|tcp)=(\d+)"#, capture: 1) {
            return try? PortNumber(text: match)
        }
        let proto = NSRegularExpression.escapedPattern(for: reportedProtocol.rawValue)
        if let match = firstMatch(in: line, pattern: #"(?i)\b\#(proto)://[^:\s]+:(\d+)"#, capture: 2) {
            return try? PortNumber(text: match)
        }
        if let match = firstMatch(in: line, pattern: #"(?i)\b(?:https|tcp)://[^:\s]+:(\d+)"#, capture: 1) {
            return try? PortNumber(text: match)
        }
        if let match = firstMatch(in: line, pattern: #"(?i)\b(?:https|tcp|[A-Za-z][A-Za-z0-9+.-]*)\s+(\d{1,5})\b"#, capture: 1) {
            return try? PortNumber(text: match)
        }
        if reportedProtocol.rawValue.lowercased() == "https",
           firstMatch(in: line, pattern: #"(?i)\bhttps://[^:\s/]+(?:\s|/|$)"#, capture: 0) != nil {
            return try? PortNumber(443)
        }
        return nil
    }

    private static func extractLocalPort(from line: String) -> PortNumber? {
        if let match = firstMatch(in: line, pattern: #"(?i)(?:127\.0\.0\.1|localhost):(\d{1,5})"#, capture: 1) {
            return try? PortNumber(text: match)
        }
        if let match = firstMatch(in: line, pattern: #"(?i)\b(?:to|->|=>)\s*(?:http://|tcp://)?(?:127\.0\.0\.1|localhost)?:?(\d{1,5})"#, capture: 1) {
            return try? PortNumber(text: match)
        }
        return nil
    }

    private static func firstMatch(in text: String, pattern: String, capture: Int) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, range: range), match.numberOfRanges > capture else {
            return nil
        }
        let captureRange = match.range(at: capture)
        guard let swiftRange = Range(captureRange, in: text) else { return nil }
        return String(text[swiftRange])
    }

    private struct JSONServeStatus: Decodable {
        var tcp: [String: JSONTCPEntry]
        var web: [String: JSONWebEntry]

        enum CodingKeys: String, CodingKey {
            case tcp = "TCP"
            case web = "Web"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            tcp = try container.decodeIfPresent([String: JSONTCPEntry].self, forKey: .tcp) ?? [:]
            web = try container.decodeIfPresent([String: JSONWebEntry].self, forKey: .web) ?? [:]
        }
    }

    private struct JSONTCPEntry: Decodable {
        var https: Bool

        enum CodingKeys: String, CodingKey {
            case https = "HTTPS"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            https = try container.decodeIfPresent(Bool.self, forKey: .https) ?? false
        }
    }

    private struct JSONWebEntry: Decodable {
        var handlers: [String: JSONWebHandler]

        enum CodingKeys: String, CodingKey {
            case handlers = "Handlers"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            handlers = try container.decodeIfPresent([String: JSONWebHandler].self, forKey: .handlers) ?? [:]
        }

        var primaryProxy: String? {
            handlers["/"]?.proxy ?? handlers.sorted { $0.key < $1.key }.compactMap { $0.value.proxy }.first
        }
    }

    private struct JSONWebHandler: Decodable {
        var proxy: String?

        enum CodingKeys: String, CodingKey {
            case proxy = "Proxy"
        }
    }
}

