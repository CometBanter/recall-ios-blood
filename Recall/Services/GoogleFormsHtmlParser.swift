import Foundation

struct HtmlParseOutcome {
    let form: ParsedFormStructure?
    let errorTitle: String?
    let errorMessage: String?

    static func success(_ form: ParsedFormStructure) -> HtmlParseOutcome {
        HtmlParseOutcome(form: form, errorTitle: nil, errorMessage: nil)
    }

    static func failure(_ title: String, _ message: String) -> HtmlParseOutcome {
        HtmlParseOutcome(form: nil, errorTitle: title, errorMessage: message)
    }
}

enum GoogleFormsHtmlParser {
    static func parseViewForm(html: String, finalUrl: String) -> HtmlParseOutcome {
        let lower = html.lowercased()
        if lower.contains("accounts.google.com/servicelogin") || lower.contains("you need permission") {
            return .failure(
                "Sign-in required",
                "This Google Form requires signing in or extra permissions. Make it public to import."
            )
        }

        guard let jsonString = extractFbPublicLoadData(from: html),
              let data = jsonString.data(using: .utf8),
              let root = (try? JSONSerialization.jsonObject(with: data)) as? [Any],
              root.count > 1,
              let formArr = root[1] as? [Any] else {
            return .failure(
                "Form data not found",
                "Could not find FB_PUBLIC_LOAD_DATA_ in the page. Make sure the link opens a public Google Form."
            )
        }

        let desc = (formArr.first as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let titleRaw = formArr.count > 8 ? (formArr[8] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) : nil
        let title = (titleRaw?.isEmpty == false ? titleRaw : extractHtmlTitle(html)) ?? "Google Form"
        let items = (formArr.count > 1 ? formArr[1] as? [Any] : nil) ?? []

        var fields: [ParsedField] = []
        var pageIndex = 0

        for rawItem in items {
            guard let arr = rawItem as? [Any], arr.count > 3 else { continue }
            let itemId = asInt64(arr[0])
            let qTitle = (arr[1] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let qDesc = (arr[2] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
            let typeId = Int(asInt64(arr[3]))

            if typeId == 8 {
                pageIndex += 1
                continue
            }
            if typeId == 6 || typeId == 11 || typeId == 12 {
                continue
            }

            let qType = QuestionType.fromGoogleTypeId(typeId)
            guard arr.count > 4, let entryBlocks = arr[4] as? [Any], !entryBlocks.isEmpty else { continue }

            if qType == .multipleChoiceGrid {
                var rows: [GridRow] = []
                var isCheckboxGrid = false
                var isReq = false
                for rb in entryBlocks {
                    guard let ra = rb as? [Any], !ra.isEmpty else { continue }
                    let entryId = asInt64(ra[0])
                    let label = (ra.count > 3 ? (ra[3] as? [Any])?.first as? String : nil)?
                        .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    let cols = ra.count > 1 ? extractChoices(ra[1]) : []
                    if ra.count > 2 && asInt64(ra[2]) == 1 { isReq = true }
                    if ra.count > 11 && asInt64(ra[11]) == 1 { isCheckboxGrid = true }
                    rows.append(GridRow(entryId: entryId, label: label, columns: cols))
                }
                if let firstRow = rows.first {
                    fields.append(ParsedField(
                        itemId: itemId,
                        entryId: firstRow.entryId,
                        title: qTitle.isEmpty ? "Grid question" : qTitle,
                        description: (qDesc?.isEmpty == false) ? qDesc : nil,
                        type: isCheckboxGrid ? .checkboxGrid : .multipleChoiceGrid,
                        required: isReq,
                        choices: firstRow.columns,
                        hasOtherOption: false,
                        gridRows: rows,
                        isEmailField: false,
                        isNumberField: false,
                        isUrlField: false,
                        isCheckboxGrid: isCheckboxGrid,
                        pageIndex: pageIndex,
                        maxScale: 5
                    ))
                }
                continue
            }

            guard let firstBlock = entryBlocks.first as? [Any], !firstBlock.isEmpty else { continue }
            let entryId = asInt64(firstBlock[0])
            guard entryId != 0 else { continue }
            let choices = firstBlock.count > 1 ? extractChoices(firstBlock[1]) : []
            let other = firstBlock.count > 1 ? hasOtherOption(firstBlock[1]) : false
            let required = firstBlock.count > 2 && asInt64(firstBlock[2]) == 1
            let maxScale = (qType == .rating || qType == .linearScale) ? max(5, choices.count) : 5

            let lowerTitle = qTitle.lowercased()
            fields.append(ParsedField(
                itemId: itemId,
                entryId: entryId,
                title: qTitle.isEmpty ? "Question" : qTitle,
                description: (qDesc?.isEmpty == false) ? qDesc : nil,
                type: qType,
                required: required,
                choices: choices,
                hasOtherOption: other,
                gridRows: [],
                isEmailField: lowerTitle.contains("email") || lowerTitle.contains("e-mail") || lowerTitle.contains("البريد"),
                isNumberField: lowerTitle.contains("number") || lowerTitle.contains("age") || lowerTitle.contains("phone"),
                isUrlField: lowerTitle.contains("website") || lowerTitle.contains("url"),
                isCheckboxGrid: false,
                pageIndex: pageIndex,
                maxScale: maxScale
            ))
        }

        let metadata = extractHiddenMetadata(html)
        return .success(ParsedFormStructure(
            title: title,
            description: (desc?.isEmpty == false) ? desc : nil,
            canonicalUrl: finalUrl,
            metadata: metadata,
            fields: fields,
            totalPages: pageIndex + 1
        ))
    }

    private static func asInt64(_ any: Any) -> Int64 {
        if let n = any as? NSNumber { return n.int64Value }
        if let i = any as? Int { return Int64(i) }
        if let s = any as? String, let v = Int64(s) { return v }
        return 0
    }

    private static func extractChoices(_ raw: Any) -> [String] {
        guard let arr = raw as? [Any] else { return [] }
        return arr.compactMap { entry in
            guard let row = entry as? [Any],
                  let s = row.first as? String else { return nil }
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }

    private static func hasOtherOption(_ raw: Any) -> Bool {
        guard let arr = raw as? [Any] else { return false }
        return arr.contains { entry in
            guard let row = entry as? [Any], row.count > 4 else { return false }
            return asInt64(row[4]) == 1
        }
    }

    private static func extractFbPublicLoadData(from html: String) -> String? {
        guard let markerRange = html.range(of: "FB_PUBLIC_LOAD_DATA_") else { return nil }
        let after = html[markerRange.upperBound...]
        guard let bracketStart = after.firstIndex(of: "[") else { return nil }

        var depth = 0
        var inString = false
        var escape = false
        var idx = bracketStart
        while idx < html.endIndex {
            let ch = html[idx]
            if inString {
                if escape {
                    escape = false
                } else if ch == "\\" {
                    escape = true
                } else if ch == "\"" {
                    inString = false
                }
            } else {
                if ch == "\"" {
                    inString = true
                } else if ch == "[" {
                    depth += 1
                } else if ch == "]" {
                    depth -= 1
                    if depth == 0 {
                        return String(html[bracketStart...idx])
                    }
                }
            }
            idx = html.index(after: idx)
        }
        return nil
    }

    private static func extractHiddenMetadata(_ html: String) -> HiddenFormMetadata {
        var meta = HiddenFormMetadata()
        if let action = firstMatch(#"action="([^"]*formResponse[^"]*)""#, in: html) {
            meta.formActionUrl = action.replacingOccurrences(of: "&amp;", with: "&")
        }
        meta.fbzx = extractHiddenInput(html, name: "fbzx")
        if let fvv = extractHiddenInput(html, name: "fvv") { meta.fvv = fvv }
        if let draft = extractHiddenInput(html, name: "draftResponse") { meta.draftResponse = draft }
        if let ph = extractHiddenInput(html, name: "pageHistory") { meta.pageHistory = ph }
        let lower = html.lowercased()
        meta.requiresEmailCollection = lower.contains("name=\"emailaddress\"") ||
            lower.contains("name='emailaddress'") ||
            lower.contains("collect email")
        return meta
    }

    private static func extractHiddenInput(_ html: String, name: String) -> String? {
        let escaped = NSRegularExpression.escapedPattern(for: name)
        return firstMatch(#"name="\#(escaped)"[^>]*value="([^"]*)""#, in: html)
    }

    private static func extractHtmlTitle(_ html: String) -> String? {
        guard let raw = firstMatch("(?is)<title[^>]*>(.*?)</title>", in: html) else { return nil }
        let cleaned = raw
            .replacingOccurrences(of: " - Google Forms", with: "")
            .replacingOccurrences(of: "&amp;", with: "&")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? nil : cleaned
    }

    private static func firstMatch(_ pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, range: nsRange),
              match.numberOfRanges > 1,
              let range = Range(match.range(at: 1), in: text) else {
            return nil
        }
        return String(text[range])
    }
}
