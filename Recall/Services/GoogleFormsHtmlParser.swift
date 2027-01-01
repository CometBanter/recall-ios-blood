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

/// Reads a public Google Form's `FB_PUBLIC_LOAD_DATA_` block. Mirrors the Android
/// `GoogleFormsHtmlParser` so both apps see the same questions, choices and flags.
enum GoogleFormsHtmlParser {
    static func parseViewForm(html: String, finalUrl: String) -> HtmlParseOutcome {
        let lowerHtml = html.lowercased()
        let lowerUrl = finalUrl.lowercased()

        if lowerUrl.contains("accounts.google.com/signin") ||
            lowerUrl.contains("accounts.google.com/v3/signin") ||
            lowerUrl.contains("accounts.google.com/servicelogin") ||
            lowerHtml.contains("accounts.google.com/servicelogin") {
            return .failure(
                "Sign-in required",
                "This Google Form requires signing in to a Google account, so anonymous junk attempts cannot access it."
            )
        }

        if lowerHtml.contains("no longer accepting responses") || lowerHtml.contains("this form is closed") {
            return .failure(
                "Form is closed",
                "This form is no longer accepting responses. Re-open it or try another form link."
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
        let settings = formArr.count > 10 ? formArr[10] as? [Any] : nil
        let emailFromSettings = detectEmailCollection(settings, html: html)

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
                if let grid = parseGridItem(
                    itemId: itemId,
                    title: qTitle.isEmpty ? "Grid Question" : qTitle,
                    description: (qDesc?.isEmpty == false) ? qDesc : nil,
                    subFields: entryBlocks,
                    pageIndex: pageIndex
                ) {
                    fields.append(grid)
                }
                continue
            }

            guard let firstBlock = entryBlocks.first as? [Any], !firstBlock.isEmpty else { continue }
            let entryId = asInt64(firstBlock[0])
            guard entryId != 0 else { continue }
            let choices = firstBlock.count > 1 ? extractChoices(firstBlock[1]) : []
            let other = firstBlock.count > 1 ? hasOtherOption(firstBlock[1]) : false
            let required = firstBlock.count > 2 && asInt64(firstBlock[2]) == 1
            let validation = parseValidationHints(firstBlock.count > 4 ? firstBlock[4] : nil, title: qTitle)
            let maxScale: Int
            if qType == .rating || qType == .linearScale {
                maxScale = choices.compactMap { Int($0) }.max() ?? 5
            } else {
                maxScale = 5
            }

            let titleLower = qTitle.lowercased()
            let isEmail = validation.isEmail ||
                (qType == .shortAnswer &&
                 (titleLower.contains("email") || titleLower.contains("e-mail") || titleLower.contains("البريد")) &&
                 !titleLower.contains("favorite"))

            fields.append(ParsedField(
                itemId: itemId,
                entryId: entryId,
                title: qTitle.isEmpty ? "Untitled question" : qTitle,
                description: (qDesc?.isEmpty == false) ? qDesc : nil,
                type: qType,
                required: required,
                choices: choices,
                hasOtherOption: other,
                gridRows: [],
                isEmailField: isEmail,
                isNumberField: validation.isNumber,
                isUrlField: validation.isUrl,
                isCheckboxGrid: false,
                pageIndex: pageIndex,
                maxScale: maxScale
            ))
        }

        var metadata = extractHiddenMetadata(html)
        if emailFromSettings { metadata.requiresEmailCollection = true }

        return .success(ParsedFormStructure(
            title: title,
            description: (desc?.isEmpty == false) ? desc : nil,
            canonicalUrl: finalUrl,
            metadata: metadata,
            fields: fields,
            totalPages: pageIndex + 1
        ))
    }

    // MARK: - Grid items

    private static func parseGridItem(
        itemId: Int64,
        title: String,
        description: String?,
        subFields: [Any],
        pageIndex: Int
    ) -> ParsedField? {
        var rows: [GridRow] = []
        var columnSet: [String] = []
        var isRequired = false
        var isCheckboxGrid = false

        for rawSub in subFields {
            guard let sub = rawSub as? [Any] else { continue }
            let entryId = asInt64(sub.first)
            let rawCols = sub.count > 1 ? (sub[1] as? [Any] ?? []) : []
            if sub.count > 2 && asInt64(sub[2]) == 1 { isRequired = true }

            let rowLabelArray: [Any]? = sub.count > 3 ? (sub[3] as? [Any]) : nil
            let rowLabel = ((rowLabelArray?.first) as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let cols = extractChoices(rawCols)
            for c in cols where !columnSet.contains(c) { columnSet.append(c) }

            if sub.count > 11, let mode = (sub[11] as? [Any])?.first as? NSNumber, mode.intValue == 1 {
                isCheckboxGrid = true
            }

            rows.append(GridRow(
                entryId: entryId,
                label: rowLabel.isEmpty ? "Row \(rows.count + 1)" : rowLabel,
                columns: cols
            ))
        }

        guard let first = rows.first else { return nil }
        return ParsedField(
            itemId: itemId,
            entryId: first.entryId,
            title: title,
            description: description,
            type: isCheckboxGrid ? .checkboxGrid : .multipleChoiceGrid,
            required: isRequired,
            choices: columnSet,
            hasOtherOption: false,
            gridRows: rows,
            isEmailField: false,
            isNumberField: false,
            isUrlField: false,
            isCheckboxGrid: isCheckboxGrid,
            pageIndex: pageIndex,
            maxScale: 5
        )
    }

    // MARK: - Validation flags

    private struct ValidationFlags {
        var isEmail = false
        var isNumber = false
        var isUrl = false
    }

    private static func parseValidationHints(_ rawValidation: Any?, title: String) -> ValidationFlags {
        var flags = ValidationFlags()
        guard let list = rawValidation as? [Any],
              let firstRule = list.first as? [Any] else { return flags }
        let ruleType = firstRule.count > 0 ? Int(asInt64(firstRule[0])) : 0
        let ruleSubType = firstRule.count > 1 ? Int(asInt64(firstRule[1])) : 0

        // Google Forms validation codes: 1 = number, 2 = text (102 = email, 103 = URL)
        flags.isNumber = ruleType == 1
        flags.isEmail = (ruleType == 2 && ruleSubType == 102) || title.lowercased().contains("e-mail")
        flags.isUrl = ruleType == 2 && ruleSubType == 103
        return flags
    }

    /// Only trusts real evidence of email collection: the hidden `emailAddress`
    /// input Google renders when a form collects emails. The settings array's
    /// slot 6 is set on forms that collect nothing, which used to stop imports
    /// at the safety screen for no reason.
    private static func detectEmailCollection(_ settings: [Any]?, html: String) -> Bool {
        let lower = html.lowercased()
        return lower.contains("name=\"emailaddress\"") || lower.contains("name='emailaddress'")
    }

    // MARK: - Small helpers

    private static func asInt64(_ any: Any?) -> Int64 {
        if let n = any as? NSNumber { return n.int64Value }
        if let i = any as? Int { return Int64(i) }
        if let s = any as? String, let v = Int64(s) { return v }
        return 0
    }

    private static func extractChoices(_ raw: Any) -> [String] {
        guard let arr = raw as? [Any] else { return [] }
        return arr.compactMap { entry in
            guard let row = entry as? [Any], let s = row.first as? String else { return nil }
            let trimmed = HtmlText.decodeEntities(s).trimmingCharacters(in: .whitespacesAndNewlines)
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
        if let action = firstMatch(#"<form[^>]*\baction="([^"]+)""#, in: html) {
            meta.formActionUrl = HtmlText.decodeEntities(action)
        } else if let action = firstMatch(#"action="([^"]*formResponse[^"]*)""#, in: html) {
            meta.formActionUrl = HtmlText.decodeEntities(action)
        }
        meta.fbzx = extractHiddenInput(html, name: "fbzx")
        if let fvv = extractHiddenInput(html, name: "fvv"), !fvv.isEmpty { meta.fvv = fvv }
        if let draft = extractHiddenInput(html, name: "draftResponse"), !draft.isEmpty { meta.draftResponse = draft }
        if let ph = extractHiddenInput(html, name: "pageHistory"), !ph.isEmpty { meta.pageHistory = ph }
        if extractHiddenInput(html, name: "emailAddress") != nil {
            meta.requiresEmailCollection = true
        }
        let lower = html.lowercased()
        if lower.contains("name=\"emailaddress\"") || lower.contains("name='emailaddress'") {
            meta.requiresEmailCollection = true
        }
        return meta
    }

    private static func extractHiddenInput(_ html: String, name: String) -> String? {
        let escaped = NSRegularExpression.escapedPattern(for: name)
        return firstMatch(#"name="\#(escaped)"[^>]*value="([^"]*)""#, in: html)
    }

    private static func extractHtmlTitle(_ html: String) -> String? {
        guard let raw = firstMatch("(?is)<title[^>]*>(.*?)</title>", in: html) else { return nil }
        let cleaned = HtmlText.decodeEntities(raw)
            .replacingOccurrences(of: " - Google Forms", with: "")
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
