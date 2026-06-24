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

        let nodeEntries = jsonEntries(
            tcp: payload.tcp,
            web: payload.web,
            tun: false,
            scopeID: "node",
            scopeDescription: nil
        )
        let serviceEntries = payload.services.flatMap { serviceName, service in
            jsonEntries(
                tcp: service.tcp,
                web: service.web,
                tun: service.tun,
                scopeID: "service:\(serviceName)",
                scopeDescription: serviceName
            )
        }

        let entries = (nodeEntries + serviceEntries)
            .sorted { first, second in
                let firstPort = first.tailscalePort?.value ?? Int.max
                let secondPort = second.tailscalePort?.value ?? Int.max
                if firstPort != secondPort { return firstPort < secondPort }
                return first.stableKey < second.stableKey
            }

        return ServeStatus(entries: entries, lastSuccessfulRefresh: now)
    }

    private static func jsonEntries(
        tcp: [String: JSONTCPEntry],
        web: [String: JSONWebEntry],
        tun: Bool,
        scopeID: String,
        scopeDescription: String?
    ) -> [ServeEntry] {
        var entries: [ServeEntry] = []

        if tun {
            entries.append(ServeEntry(
                id: "\(scopeID)|tun",
                reportedProtocol: ReportedProtocol("tun"),
                tailscalePort: nil,
                localServicePort: nil,
                displayState: .unsupported,
                validationIssue: "TUN service is display-only in this version.",
                sourceLine: decorated("tun (L3 forwarding)", scopeDescription: scopeDescription)
            ))
        }

        for (host, webEntry) in web {
            guard let tailscalePort = extractTailscalePort(fromWebHost: host) else { continue }
            let protocolName = webProtocolName(for: tcp[String(tailscalePort.value)])

            for (mount, handler) in webEntry.handlers.sorted(by: { lhs, rhs in
                if lhs.key.count != rhs.key.count { return lhs.key.count < rhs.key.count }
                return lhs.key < rhs.key
            }) {
                guard let detail = handler.detail else { continue }
                entries.append(ServeEntry(
                    id: "\(scopeID)|web|\(host)|\(mount)",
                    reportedProtocol: ReportedProtocol(protocolName),
                    tailscalePort: tailscalePort,
                    localServicePort: handler.localPort,
                    displayState: .running,
                    sourceLine: decorated("\(host) \(mount) \(handler.kind) \(detail)", scopeDescription: scopeDescription)
                ))
            }
        }

        for (portText, tcpEntry) in tcp {
            guard let target = tcpEntry.tcpForward,
                  let tailscalePort = try? PortNumber(text: portText)
            else { continue }

            entries.append(ServeEntry(
                id: "\(scopeID)|tcp|\(portText)",
                reportedProtocol: ReportedProtocol("tcp"),
                tailscalePort: tailscalePort,
                localServicePort: extractLocalPort(fromProxy: target),
                displayState: .running,
                sourceLine: decorated("tcp \(portText) -> \(target)", scopeDescription: scopeDescription)
            ))
        }

        return entries
    }

    private static func webProtocolName(for tcpEntry: JSONTCPEntry?) -> String {
        if tcpEntry?.http == true { return "http" }
        return "https"
    }

    private static func decorated(_ text: String, scopeDescription: String?) -> String {
        guard let scopeDescription, !scopeDescription.isEmpty else { return text }
        return "\(text) (\(scopeDescription))"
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
        var services: [String: JSONServiceConfig]

        enum CodingKeys: String, CodingKey {
            case tcp = "TCP"
            case web = "Web"
            case services = "Services"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            tcp = try container.decodeIfPresent([String: JSONTCPEntry].self, forKey: .tcp) ?? [:]
            web = try container.decodeIfPresent([String: JSONWebEntry].self, forKey: .web) ?? [:]
            services = try container.decodeIfPresent([String: JSONServiceConfig].self, forKey: .services) ?? [:]
        }
    }

    private struct JSONServiceConfig: Decodable {
        var tcp: [String: JSONTCPEntry]
        var web: [String: JSONWebEntry]
        var tun: Bool

        enum CodingKeys: String, CodingKey {
            case tcp = "TCP"
            case web = "Web"
            case tun = "Tun"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            tcp = try container.decodeIfPresent([String: JSONTCPEntry].self, forKey: .tcp) ?? [:]
            web = try container.decodeIfPresent([String: JSONWebEntry].self, forKey: .web) ?? [:]
            tun = try container.decodeIfPresent(Bool.self, forKey: .tun) ?? false
        }
    }

    private struct JSONTCPEntry: Decodable {
        var https: Bool
        var http: Bool
        var tcpForward: String?

        enum CodingKeys: String, CodingKey {
            case https = "HTTPS"
            case http = "HTTP"
            case tcpForward = "TCPForward"
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            https = try container.decodeIfPresent(Bool.self, forKey: .https) ?? false
            http = try container.decodeIfPresent(Bool.self, forKey: .http) ?? false
            tcpForward = try container.decodeIfPresent(String.self, forKey: .tcpForward)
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
    }

    private struct JSONWebHandler: Decodable {
        var path: String?
        var proxy: String?
        var text: String?
        var redirect: String?

        enum CodingKeys: String, CodingKey {
            case path = "Path"
            case proxy = "Proxy"
            case text = "Text"
            case redirect = "Redirect"
        }

        var kind: String {
            if path != nil { return "path" }
            if proxy != nil { return "proxy" }
            if text != nil { return "text" }
            if redirect != nil { return "redirect" }
            return "handler"
        }

        var detail: String? {
            path ?? proxy ?? text ?? redirect
        }

        var localPort: PortNumber? {
            guard let proxy else { return nil }
            return extractLocalPort(fromProxy: proxy)
        }
    }
}

