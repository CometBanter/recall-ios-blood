import Foundation

enum GoogleFormsUrlValidator {
    static func normalizeInput(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            return trimmed
        }
        return "https://\(trimmed)"
    }

    static func isValidGoogleFormUrl(_ raw: String) -> Bool {
        let normalized = normalizeInput(raw)
        guard let url = URL(string: normalized),
              let host = url.host?.lowercased() else {
            return false
        }
        let path = url.path.lowercased()
        if host == "forms.gle" {
            return path.count > 1
        }
        return (host == "docs.google.com" || host.hasSuffix(".docs.google.com")) &&
            path.contains("/forms/")
    }

    static func toFormResponseUrl(_ canonicalUrl: String, formActionOverride: String? = nil) -> String {
        if let override = formActionOverride?.trimmingCharacters(in: .whitespacesAndNewlines),
           !override.isEmpty, override.contains("/formResponse") {
            return override
        }
        let base = canonicalUrl.components(separatedBy: "?").first ?? canonicalUrl
        if base.hasSuffix("/viewform") {
            return String(base.dropLast("/viewform".count)) + "/formResponse"
        }
        if base.hasSuffix("/formResponse") {
            return base
        }
        return base.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/formResponse"
    }

    /// Resolves a viewscore href that may be absolute, protocol-relative or root-relative.
    static func resolveRelativeUrl(base: String, relative: String) -> String {
        let rel = relative.trimmingCharacters(in: .whitespacesAndNewlines)
        if rel.isEmpty { return rel }
        let lower = rel.lowercased()
        if lower.hasPrefix("http://") || lower.hasPrefix("https://") { return rel }
        if rel.hasPrefix("//") { return "https:\(rel)" }
        guard let baseUrl = URL(string: base) else { return rel }
        if rel.hasPrefix("/") {
            var comps = URLComponents()
            comps.scheme = baseUrl.scheme ?? "https"
            comps.host = baseUrl.host
            return comps.string.map { "\($0)\(rel)" } ?? "https://docs.google.com\(rel)"
        }
        if let resolved = URL(string: rel, relativeTo: baseUrl)?.absoluteURL.absoluteString {
            return resolved
        }
        return rel
    }

    static func sanitizeFileName(_ title: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_-"))
        let cleaned = title.trimmingCharacters(in: .whitespacesAndNewlines)
            .unicodeScalars
            .map { allowed.contains($0) ? String($0) : "_" }
            .joined()
        let collapsed = cleaned.replacingOccurrences(
            of: "_+",
            with: "_",
            options: .regularExpression
        ).trimmingCharacters(in: CharacterSet(charactersIn: "_"))
        let base = collapsed.isEmpty ? "recall_exam" : String(collapsed.prefix(60))
        return "\(base).json"
    }
}
