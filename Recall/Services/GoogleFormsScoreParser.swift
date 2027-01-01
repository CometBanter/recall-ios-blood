import Foundation

/// Port of the Android `GoogleFormsScoreParser` (recall-blood): reads the
/// Google Forms "View score" page from both its HTML and its rendered plain
/// text, then keeps whichever pass found more answers per question.
enum GoogleFormsScoreParser {

    // MARK: - Regexes

    private static let viewScoreHrefRegex = regex(#"(?:href|data-href)\s*=\s*["']([^"']*viewscore\?[^"']*)["']"#)
    private static let viewScoreGenericRegex = regex(#"https://docs\.google\.com/forms/[^"'\s<>\\]*viewscore\?[^"'\s<>\\]+"#)
    private static let viewScoreRelativeRegex = regex(#"/forms/d/[^"'\s<>\\]+/viewscore\?[^"'\s<>\\]+"#)
    private static let totalPointsRegex = regex(#"(?:Total points|Score|إجمالي النقاط|النقاط)[^0-9٠-٩]{0,24}([0-9٠-٩]+(?:\.[0-9٠-٩]+)?)\s*/\s*([0-9٠-٩]+(?:\.[0-9٠-٩]+)?)"#)
    private static let ariaScoreRegex = regex(#"aria-label="([0-9٠-٩]+(?:\.[0-9٠-٩]+)?)\s*(?:out of|/|من)\s*([0-9٠-٩]+(?:\.[0-9٠-٩]+)?)\s*(?:points?|نقط[ةه]|نقاط)"#)
    private static let inlineFractionRegex = regex(#"\b([0-9٠-٩]+(?:\.[0-9٠-٩]+)?)\s*/\s*([0-9٠-٩]+(?:\.[0-9٠-٩]+)?)\b"#)
    private static let htmlTagRegex = regex(#"<[^>]+>"#)
    private static let scriptStyleRegex = regex(#"(?is)<(script|style)[^>]*>.*?</\1>"#)
    private static let listItemSplitRegex = regex(#"(?i)<div[^>]*\brole\s*=\s*["']listitem["'][^>]*>"#)
    private static let correctAnswerMarkerRegex = regex(#"(?i)(?:Correct\s+answers?|Right\s+answers?|الإجاب[ةه]\s+الصحيح[ةه]|الإجابات\s+الصحيح[ةه]|إجاب[ةه]\s+صحيح[ةه]|الرد\s+الصحيح)"#)
    private static let inlineCorrectAnswerRegex = regex(#"(?i)(?:Correct\s+answers?|Right\s+answers?|الإجاب[ةه]\s+الصحيح[ةه]|الإجابات\s+الصحيح[ةه]|إجاب[ةه]\s+صحيح[ةه]|الرد\s+الصحيح)\s*:?\s*([^\n]+)"#)
    private static let whitespaceRegex = regex(#"\s+"#)

    private static func regex(_ pattern: String) -> NSRegularExpression? {
        try? NSRegularExpression(pattern: pattern)
    }

    // MARK: - URL helpers

    static func unescapeUrl(_ raw: String) -> String {
        var out = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let pairs: [(String, String)] = [
            ("\\/", "/"),
            ("\\u003d", "="), ("\\u003D", "="),
            ("\\u0026", "&"),
            ("\\x3d", "="), ("\\x3D", "="),
            ("\\x26", "&"),
            ("&#61;", "="), ("&#x3d;", "="), ("&#x3D;", "="),
            ("&#38;", "&"), ("&#x26;", "&"),
            ("&amp;", "&")
        ]
        for (from, to) in pairs {
            out = out.replacingOccurrences(of: from, with: to, options: .caseInsensitive)
        }
        return out
    }

    private static func normalizeDigits(_ text: String) -> String {
        BidiHelper.normalizeArabicDigits(text)
    }

    // MARK: - Submission confirmation page

    static func parseFormResponsePage(html: String, finalUrl: String) -> ResponsePageParseResult {
        let lower = html.lowercased()

        if finalUrl.lowercased().contains("accounts.google.com") {
            return ResponsePageParseResult(
                submittedSuccessfully: false,
                viewScoreUrl: nil,
                confirmationMessage: nil,
                errorReason: "Form redirected to Google Sign-In during submission."
            )
        }

        let normalizedForUrls = unescapeUrl(html)

        var viewScoreMatch: String? = nil
        if let m = firstGroup(viewScoreHrefRegex, in: html) {
            viewScoreMatch = unescapeUrl(m)
        } else if let m = firstMatch(viewScoreGenericRegex, in: normalizedForUrls) {
            viewScoreMatch = m
        } else if let m = firstMatch(viewScoreRelativeRegex, in: normalizedForUrls) {
            viewScoreMatch = m
        }

        let resolvedViewScore = viewScoreMatch.map {
            GoogleFormsUrlValidator.resolveRelativeUrl(base: finalUrl, relative: $0)
        }

        let confirmed = resolvedViewScore != nil ||
            lower.contains("your response has been recorded") ||
            lower.contains("submit another response") ||
            lower.contains("freebirdformviewerviewresponseconfirmationmessage") ||
            html.contains("تم تسجيل ردك") ||
            html.contains("إرسال رد آخر") ||
            html.contains("عرض النتيجة")

        let errorReason: String?
        if confirmed {
            errorReason = nil
        } else if lower.contains("recaptcha") || lower.contains("captcha") {
            errorReason = "Form requires CAPTCHA verification before submitting."
        } else if lower.contains("already responded") || lower.contains("one response") ||
                    html.contains("أرسلت رد") || html.contains("رد واحد فقط") {
            errorReason = "Form limits users to 1 response and requires Google Sign-In."
        } else if lower.contains("this is a required question") || html.contains("هذا السؤال مطلوب") {
            errorReason = "Google rejected the attempt due to a required field format or multi-page validation."
        } else {
            errorReason = "Could not confirm submission (form may have strict validation or require sign-in)."
        }

        let confirmationMessage: String?
        if resolvedViewScore != nil {
            confirmationMessage = "Junk attempt submitted! View score link found."
        } else if confirmed {
            confirmationMessage = "Junk attempt submitted, but this form does not release answers immediately."
        } else {
            confirmationMessage = nil
        }

        return ResponsePageParseResult(
            submittedSuccessfully: confirmed,
            viewScoreUrl: resolvedViewScore,
            confirmationMessage: confirmationMessage,
            errorReason: errorReason
        )
    }

    // MARK: - Score page

    /// Parses raw HTML plus the rendered `document.body.innerText` (when the app
    /// has it) and returns whichever source found more explicit answers per question.
    static func parseViewScoreTextOrHtml(
        html: String,
        plainText: String,
        fields: [ParsedField]
    ) -> ScorePageParseResult {
        let htmlResult = html.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? ScorePageParseResult(scoreSummary: nil, questionScores: [])
            : parseViewScorePage(html: html, fields: fields)
        let htmlCount = htmlResult.questionScores.filter {
            !$0.explicitCorrectAnswers.isEmpty || $0.isMarkedCorrect
        }.count

        if plainText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return htmlResult
        }

        let textResult = parseViewScorePlainText(plainText: plainText, fields: fields)
        let textCount = textResult.questionScores.filter {
            !$0.explicitCorrectAnswers.isEmpty || $0.isMarkedCorrect
        }.count

        if textCount > htmlCount {
            return ScorePageParseResult(
                scoreSummary: textResult.scoreSummary ?? htmlResult.scoreSummary,
                questionScores: textResult.questionScores
            )
        }

        let merged = fields.enumerated().map { idx, field -> QuestionScoreInfo in
            let h = idx < htmlResult.questionScores.count ? htmlResult.questionScores[idx] : nil
            let t = idx < textResult.questionScores.count ? textResult.questionScores[idx] : nil
            if let h, !h.explicitCorrectAnswers.isEmpty || h.isMarkedCorrect { return h }
            if let t, !t.explicitCorrectAnswers.isEmpty || t.isMarkedCorrect { return t }
            if var h {
                if h.feedback == nil { h.feedback = t?.feedback }
                return h
            }
            return t ?? QuestionScoreInfo(questionTitle: field.title)
        }

        return ScorePageParseResult(
            scoreSummary: htmlResult.scoreSummary ?? textResult.scoreSummary,
            questionScores: merged
        )
    }

    static func parseViewScorePage(html: String, fields: [ParsedField]) -> ScorePageParseResult {
        let withoutScripts = scriptStyleRegex?.stringByReplacingMatches(
            in: html,
            range: NSRange(html.startIndex..<html.endIndex, in: html),
            withTemplate: "\n"
        ) ?? html

        var scoreSummary: String? = nil
        if let m = firstGroups(totalPointsRegex, in: withoutScripts) {
            scoreSummary = "\(normalizeDigits(m.0)) / \(normalizeDigits(m.1))"
        } else if let m = firstGroups(ariaScoreRegex, in: withoutScripts) {
            scoreSummary = "\(normalizeDigits(m.0)) / \(normalizeDigits(m.1))"
        }

        // Strategy 1: slice the HTML around each question title, in document order.
        let blocks = sliceQuestionBlocks(html: withoutScripts, fields: fields)
        let sliced = fields.enumerated().map { idx, field -> QuestionScoreInfo in
            let block = idx < blocks.count ? blocks[idx] : ""
            return parseSingleQuestionBlock(block, field: field)
        }

        // Strategy 2: fall back to `role="listitem"` chunks for anything strategy 1 missed.
        let chunks = splitListItems(withoutScripts)
        guard !chunks.isEmpty else {
            return ScorePageParseResult(scoreSummary: scoreSummary, questionScores: sliced)
        }

        let normalizedChunks: [(html: String, text: String)] = chunks.map { chunk in
            (chunk, normalizeForMatch(htmlToReadableLines(chunk).joined(separator: " ")))
        }

        let final = fields.enumerated().map { idx, field -> QuestionScoreInfo in
            let primary = sliced[idx]
            if !primary.explicitCorrectAnswers.isEmpty || primary.isMarkedCorrect { return primary }
            let needle = normalizeForMatch(field.title)
            guard needle.count >= 2 else { return primary }
            guard let matched = normalizedChunks.first(where: { $0.text.contains(needle) })?.html else {
                return primary
            }
            let fallback = parseSingleQuestionBlock(matched, field: field)
            return (!fallback.explicitCorrectAnswers.isEmpty || fallback.isMarkedCorrect) ? fallback : primary
        }

        return ScorePageParseResult(scoreSummary: scoreSummary, questionScores: final)
    }

    static func parseViewScorePlainText(plainText: String, fields: [ParsedField]) -> ScorePageParseResult {
        var scoreSummary: String? = nil
        if let m = firstGroups(totalPointsRegex, in: plainText) {
            scoreSummary = "\(normalizeDigits(m.0)) / \(normalizeDigits(m.1))"
        }

        let blocks = sliceQuestionBlocks(html: plainText, fields: fields)
        let scores = fields.enumerated().map { idx, field -> QuestionScoreInfo in
            let block = idx < blocks.count ? blocks[idx] : ""
            if block.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return QuestionScoreInfo(questionTitle: field.title)
            }
            let lines = block
                .components(separatedBy: .newlines)
                .map { $0.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression) }
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            return parseScoreFromLines(lines: lines, rawBlock: block, field: field)
        }

        return ScorePageParseResult(scoreSummary: scoreSummary, questionScores: scores)
    }

    // MARK: - Slicing

    private static func sliceQuestionBlocks(html: String, fields: [ParsedField]) -> [String] {
        guard !fields.isEmpty else { return [] }

        var positions: [Int] = []
        var searchFrom = html.startIndex

        for field in fields {
            let escapedTitle = escapeForSearch(field.title)
            let compactTitle = field.title.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            var candidates = [field.title, escapedTitle, compactTitle].filter { !$0.isEmpty }
            var seen = Set<String>()
            candidates = candidates.filter { seen.insert($0).inserted }

            var found: String.Index? = nil
            for cand in candidates {
                if let r = html.range(of: cand, options: .caseInsensitive, range: searchFrom..<html.endIndex) {
                    found = r.lowerBound
                    break
                }
            }
            if found == nil {
                for cand in candidates {
                    if let r = html.range(of: cand, options: .caseInsensitive, range: html.startIndex..<html.endIndex) {
                        found = r.lowerBound
                        break
                    }
                }
            }
            // Titles that wrap across tags: match the first 18+ characters.
            if found == nil && compactTitle.count > 18 {
                let prefix = String(compactTitle.prefix(18)).trimmingCharacters(in: .whitespaces)
                if !prefix.isEmpty {
                    if let r = html.range(of: prefix, options: .caseInsensitive, range: searchFrom..<html.endIndex) {
                        found = r.lowerBound
                    } else if let r = html.range(of: prefix, options: .caseInsensitive, range: html.startIndex..<html.endIndex) {
                        found = r.lowerBound
                    }
                }
            }

            positions.append(found.map { html.distance(from: html.startIndex, to: $0) } ?? -1)
            if let found {
                let advance = max(field.title.count, 1)
                searchFrom = html.index(found, offsetBy: advance, limitedBy: html.endIndex) ?? html.endIndex
            }
        }

        return positions.enumerated().map { index, start in
            guard start >= 0 else { return "" }
            let startIdx = html.index(html.startIndex, offsetBy: start)
            let nextStart = positions.dropFirst(index + 1).first(where: { $0 > start }) ?? html.count
            let endIdx = html.index(html.startIndex, offsetBy: min(nextStart, html.count))
            return String(html[startIdx..<endIdx])
        }
    }

    private static func splitListItems(_ html: String) -> [String] {
        guard let re = listItemSplitRegex else { return [] }
        let ns = html as NSString
        let matches = re.matches(in: html, range: NSRange(location: 0, length: ns.length))
        guard matches.count > 0 else { return [] }
        var chunks: [String] = []
        for (i, m) in matches.enumerated() {
            let start = m.range.location + m.range.length
            let end = i + 1 < matches.count ? matches[i + 1].range.location : ns.length
            if end > start {
                chunks.append(ns.substring(with: NSRange(location: start, length: end - start)))
            }
        }
        return chunks
    }

    // MARK: - Per-question parsing

    private static func parseSingleQuestionBlock(_ blockHtml: String, field: ParsedField) -> QuestionScoreInfo {
        if blockHtml.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return QuestionScoreInfo(questionTitle: field.title)
        }
        let lines = htmlToReadableLines(blockHtml)
        return parseScoreFromLines(lines: lines, rawBlock: blockHtml, field: field)
    }

    private static func parseScoreFromLines(
        lines: [String],
        rawBlock: String,
        field: ParsedField
    ) -> QuestionScoreInfo {
        let joined = lines.joined(separator: "\n")

        var earned: Double? = nil
        var possible: Double? = nil
        if let m = firstGroups(ariaScoreRegex, in: rawBlock) {
            earned = Double(normalizeDigits(m.0))
            possible = Double(normalizeDigits(m.1))
        } else {
            let headerSample = lines.prefix(5).joined(separator: " ")
            if let m = firstGroups(inlineFractionRegex, in: headerSample) {
                earned = Double(normalizeDigits(m.0))
                possible = Double(normalizeDigits(m.1))
            }
        }

        let markedCorrect = (earned != nil && possible != nil && (possible ?? 0) > 0 && (earned ?? 0) >= (possible ?? 0)) ||
            rawBlock.range(of: #"aria-label="Correct""#, options: .caseInsensitive) != nil ||
            rawBlock.contains("aria-label=\"صحيح\"")

        let explicit = extractCorrectAnswersFromLines(lines: lines, field: field)
        let feedback = extractFeedbackFromLines(lines: lines)
        var answers = explicit
        if answers.isEmpty,
           let re = correctAnswerMarkerRegex,
           re.firstMatch(in: joined, range: NSRange(joined.startIndex..<joined.endIndex, in: joined)) != nil {
            answers = extractCorrectAnswersInlineFallback(joined: joined, field: field)
        }

        return QuestionScoreInfo(
            questionTitle: field.title,
            pointsEarned: earned,
            pointsPossible: possible,
            explicitCorrectAnswers: answers,
            feedback: feedback,
            isMarkedCorrect: markedCorrect
        )
    }

    private static func isCorrectAnswerHeading(_ line: String) -> Bool {
        let clean = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = clean.lowercased()
        let exact = ["correct answer", "correct answers", "right answer", "right answers"]
        if exact.contains(lower) { return true }
        if lower.hasPrefix("correct answer:") || lower.hasPrefix("correct answers:") ||
            lower.hasPrefix("right answer:") || lower.hasPrefix("right answers:") {
            return true
        }
        let arabicExact = ["الإجابة الصحيحة", "الإجابات الصحيحة", "إجابة صحيحة", "الرد الصحيح"]
        if arabicExact.contains(clean) { return true }
        return ["الإجابة الصحيحة:", "الإجابات الصحيحة:", "إجابة صحيحة:", "الرد الصحيح:"]
            .contains { clean.hasPrefix($0) }
    }

    private static func extractCorrectAnswersFromLines(lines: [String], field: ParsedField) -> [String] {
        guard let markerIndex = lines.firstIndex(where: isCorrectAnswerHeading) else { return [] }

        let markerLine = lines[markerIndex]
        var results: [String] = []

        if let colon = markerLine.firstIndex(of: ":") {
            let inline = String(markerLine[markerLine.index(after: colon)...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !inline.isEmpty {
                results.append(contentsOf: splitAnswerTokens(inline, field: field))
            }
        }

        var i = markerIndex + 1
        while i < lines.count {
            let line = lines[i].trimmingCharacters(in: .whitespacesAndNewlines)
            i += 1
            if line.isEmpty { continue }
            let lower = line.lowercased()
            let stop = lower == "feedback" || lower.hasPrefix("feedback:") ||
                line == "الملاحظات" || line.hasPrefix("الملاحظات:") || line == "تعليقات" ||
                lower.hasPrefix("this form was created inside") ||
                lower.hasPrefix("this content is neither created") ||
                lower == "google forms" || line == "نماذج Google" ||
                lower.hasPrefix("report abuse") ||
                lower == "required" || line == "مطلوب" ||
                lower == "view score" || line == "عرض النتيجة"
            if stop { break }
            if lower.hasPrefix("points:") || line.hasPrefix("النقاط:") { continue }
            results.append(line)
            if results.count >= 15 { break }
        }

        var seen = Set<String>()
        return results
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .filter { seen.insert($0).inserted }
    }

    private static func extractCorrectAnswersInlineFallback(joined: String, field: ParsedField) -> [String] {
        guard let raw = firstGroup(inlineCorrectAnswerRegex, in: joined) else { return [] }
        return splitAnswerTokens(raw.trimmingCharacters(in: .whitespacesAndNewlines), field: field)
    }

    private static func splitAnswerTokens(_ raw: String, field: ParsedField) -> [String] {
        if !field.choices.isEmpty {
            let matched = field.choices.filter { raw.range(of: $0, options: .caseInsensitive) != nil }
            if !matched.isEmpty { return matched }
        }
        return raw
            .components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private static func extractFeedbackFromLines(lines: [String]) -> String? {
        guard let idx = lines.firstIndex(where: { line in
            let lower = line.lowercased()
            return lower == "feedback" || lower.hasPrefix("feedback:") ||
                line == "الملاحظات" || line.hasPrefix("الملاحظات:") || line == "تعليقات"
        }) else { return nil }

        var collected: [String] = []
        if let colon = lines[idx].firstIndex(of: ":") {
            let inline = String(lines[idx][lines[idx].index(after: colon)...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !inline.isEmpty { collected.append(inline) }
        }
        var i = idx + 1
        while i < lines.count {
            let line = lines[i].trimmingCharacters(in: .whitespacesAndNewlines)
            i += 1
            if line.isEmpty { continue }
            let lower = line.lowercased()
            if lower == "google forms" || line == "نماذج Google" ||
                lower.hasPrefix("this content is neither created") ||
                lower.hasPrefix("report abuse") {
                break
            }
            collected.append(line)
            if collected.count >= 4 { break }
        }
        let joined = collected.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return joined.isEmpty ? nil : joined
    }

    // MARK: - Text helpers

    static func htmlToReadableLines(_ htmlFragment: String) -> [String] {
        var text = htmlFragment
        if let re = regex(#"(?i)</?(?:div|p|li|tr|br|h[1-6]|section|label)[^>]*>"#) {
            text = re.stringByReplacingMatches(
                in: text,
                range: NSRange(text.startIndex..<text.endIndex, in: text),
                withTemplate: "\n"
            )
        }
        if let re = htmlTagRegex {
            text = re.stringByReplacingMatches(
                in: text,
                range: NSRange(text.startIndex..<text.endIndex, in: text),
                withTemplate: " "
            )
        }
        return text
            .components(separatedBy: "\n")
            .map { line in
                HtmlText.decodeEntities(line)
                    .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
            .filter { !$0.isEmpty }
    }

    private static func normalizeForMatch(_ text: String) -> String {
        HtmlText.decodeEntities(text)
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "\u{2018}", with: "'")
            .replacingOccurrences(of: "\u{201C}", with: "\"")
            .replacingOccurrences(of: "\u{201D}", with: "\"")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    private static func escapeForSearch(_ text: String) -> String {
        text
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private static func firstMatch(_ re: NSRegularExpression?, in text: String) -> String? {
        guard let re else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let m = re.firstMatch(in: text, range: range) else { return nil }
        return (text as NSString).substring(with: m.range)
    }

    private static func firstGroup(_ re: NSRegularExpression?, in text: String) -> String? {
        guard let re else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let m = re.firstMatch(in: text, range: range), m.numberOfRanges > 1 else { return nil }
        return (text as NSString).substring(with: m.range(at: 1))
    }

    private static func firstGroups(_ re: NSRegularExpression?, in text: String) -> (String, String)? {
        guard let re else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let m = re.firstMatch(in: text, range: range), m.numberOfRanges > 2 else { return nil }
        return ((text as NSString).substring(with: m.range(at: 1)),
                (text as NSString).substring(with: m.range(at: 2)))
    }
}

/// Small HTML entity decoder shared by the parsers.
enum HtmlText {
    static func decodeEntities(_ raw: String) -> String {
        guard raw.contains("&") else { return raw }
        var text = raw
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&apos;", with: "'")
            .replacingOccurrences(of: "&amp;", with: "&")

        guard let re = try? NSRegularExpression(pattern: #"&#(x?)([0-9a-fA-F]+);"#) else { return text }
        let ns = text as NSString
        let matches = re.matches(in: text, range: NSRange(location: 0, length: ns.length))
        for m in matches.reversed() {
            let isHex = ns.substring(with: m.range(at: 1)).lowercased() == "x"
            let digits = ns.substring(with: m.range(at: 2))
            let value = UInt32(digits, radix: isHex ? 16 : 10)
            if let value, let scalar = Unicode.Scalar(value) {
                text = (text as NSString).replacingCharacters(in: m.range, with: String(Character(scalar)))
            }
        }
        return text
    }
}
