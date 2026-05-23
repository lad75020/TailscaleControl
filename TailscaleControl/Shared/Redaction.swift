import Foundation

public enum Redaction {
    private static let tokenPatterns = [
        #"(?i)(authkey|token|secret|password|bearer)[=:]\S+"#,
        #"tskey-[A-Za-z0-9_-]+"#,
        #"/(?:Users|Volumes|private|var|tmp)/[^\s]+"#
    ]

    public static func sanitize(_ raw: String) -> String {
        var result = raw
        for pattern in tokenPatterns {
            result = result.replacingOccurrences(
                of: pattern,
                with: "[redacted]",
                options: .regularExpression
            )
        }
        result = result.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return String(result.trimmingCharacters(in: .whitespacesAndNewlines).prefix(240))
    }

    public static func userMessage(from raw: String, fallback: String) -> String {
        let sanitized = sanitize(raw)
        return sanitized.isEmpty ? fallback : sanitized
    }
}

