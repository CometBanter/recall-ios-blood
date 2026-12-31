import Foundation

enum GoogleFormsScoreParser {
    static func unescapeUrl(_ raw: String) -> String {
        raw.replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "\\u003d", with: "=")
            .replacingOccurrences(of: "\\u0026", with: "&")
            .replacingOccurrences(of: "\\/", with: "/")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func parseFormResponsePage(html: String, finalUrl: String) -> ResponsePageParseResult {
        let lower = html.lowercased()
        let submitted = finalUrl.lowercased().contains("formresponse") &&
            !lower.contains("this is a required question") &&
            (lower.contains("freebirdformviewerviewresponseconfirmationmessage") ||
             lower.contains("your response has been recorded") ||
             lower.contains("تم تسجيل ردك") ||
             lower.contains("viewscore") ||
             lower.contains("view score") ||
             lower.contains("عرض النتيجة"))

        var viewScoreUrl: String? = nil
        let patterns = [
            #"(?i)href="([^"]*viewscore[^"]*)""#,
            #"(?i)data-href="([^"]*viewscore[^"]*)""#,
            #"(?i)(https://docs\.google\.com/forms/[^\s"'<>]*viewscore[^\s"'<>]*)"#
        ]
        for pat in patterns {
            if let found = firstMatch(pat, in: html) {
                var u = unescapeUrl(found)
                if u.hasPrefix("/") { u = "https://docs.google.com\(u)" }
                viewScoreUrl = u
                break
            }
        }

        let errReason: String?
        if submitted {
            errReason = nil
        } else if lower.contains("this is a required question") {
            errReason = "A required field could not be auto-filled."
        } else if lower.contains("already responded") {
            errReason = "This form only allows one response per person."
        } else {
            errReason = "Could not confirm form submission."
        }

        return ResponsePageParseResult(
            submittedSuccessfully: submitted,
            viewScoreUrl: viewScoreUrl,
            confirmationMessage: submitted ? "Response recorded." : nil,
            errorReason: errReason
        )
    }

    static func parseViewScorePage(html: String, fields: [ParsedField]) -> ScorePageParseResult {
        let plain = stripHtml(html)
        return parseViewScoreTextOrHtml(html: html, plainText: plain, fields: fields)
    }

    static func parseViewScoreTextOrHtml(
        html: String,
        plainText: String,
        fields: [ParsedField]
    ) -> ScorePageParseResult {
        let workingText = plainText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? stripHtml(html)
            : plainText
        let normalized = BidiHelper.normalizeArabicDigits(workingText)

        let scoreSummary = firstMatch(#"(\d+(?:\.\d+)?\s*/\s*\d+(?:\.\d+)?)"#, in: normalized)?
            .replacingOccurrences(of: " ", with: "")

        let lines = workingText
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        let correctMarkers = [
            "correct answer", "correct answers",
            "الإجابة الصحيحة", "الاجابة الصحيحة", "الإجابات الصحيحة"
        ]
        let feedbackMarkers = ["feedback", "ملاحظات", "التعليق"]
        let pointsRegex = try? NSRegularExpression(pattern: #"(\d+(?:\.\d+)?)\s*/\s*(\d+(?:\.\d+)?)"#)

        var scores: [QuestionScoreInfo] = []
        for (idx, field) in fields.enumerated() {
            var info = QuestionScoreInfo(questionTitle: field.title)
            if let start = findQuestionLine(lines, title: field.title, from: 0) {
                let nextStart: Int
                if idx + 1 < fields.count,
                   let foundNext = findQuestionLine(lines, title: fields[idx + 1].title, from: start + 1) {
                    nextStart = foundNext
                } else {
                    nextStart = min(lines.count, start + 26)
                }
                let block = Array(lines[start..<nextStart])
                var i = 0
                while i < block.count {
                    let lower = block[i].lowercased()
                    if info.pointsEarned == nil,
                       let re = pointsRegex {
                        let normLine = BidiHelper.normalizeArabicDigits(block[i])
                        let ns = NSRange(normLine.startIndex..<normLine.endIndex, in: normLine)
                        if let m = re.firstMatch(in: normLine, range: ns),
                           let r1 = Range(m.range(at: 1), in: normLine),
                           let r2 = Range(m.range(at: 2), in: normLine),
                           let e = Double(normLine[r1]),
                           let p = Double(normLine[r2]) {
                            info.pointsEarned = e
                            info.pointsPossible = p
                            if p > 0 && abs(e - p) < 0.0001 {
                                info.isMarkedCorrect = true
                            }
                        }
                    }

                    if correctMarkers.contains(where: { lower.contains($0) }) {
                        var j = i + 1
                        while j < block.count {
                            let cand = block[j].trimmingCharacters(in: .whitespacesAndNewlines)
                            let candLower = cand.lowercased()
                            let normCand = BidiHelper.normalizeArabicDigits(cand)
                            let isPoints = pointsRegex.map { re in
                                re.firstMatch(in: normCand, range: NSRange(normCand.startIndex..<normCand.endIndex, in: normCand)) != nil
                            } ?? false
                            if cand.isEmpty || feedbackMarkers.contains(where: { candLower.contains($0) }) || isPoints {
                                break
                            }
                            if !info.explicitCorrectAnswers.contains(cand) {
                                info.explicitCorrectAnswers.append(cand)
                            }
                            j += 1
                        }
                        i = j
                        continue
                    }

                    if feedbackMarkers.contains(where: { lower.contains($0) }), i + 1 < block.count {
                        info.feedback = block[i + 1]
                    }
                    i += 1
                }
            }
            scores.append(info)
        }

        return ScorePageParseResult(scoreSummary: scoreSummary, questionScores: scores)
    }

    private static func findQuestionLine(_ lines: [String], title: String, from: Int) -> Int? {
        let needle = title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !needle.isEmpty, from < lines.count else { return nil }
        let shortNeedle = String(needle.prefix(28))
        for i in from..<lines.count {
            let lower = lines[i].lowercased()
            if lower.contains(needle) || (shortNeedle.count >= 10 && lower.contains(shortNeedle)) {
                return i
            }
        }
        return nil
    }

    private static func stripHtml(_ html: String) -> String {
        var text = html
        if let scriptRe = try? NSRegularExpression(pattern: "(?is)<(script|style)[^>]*>.*?</(script|style)>") {
            text = scriptRe.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text), withTemplate: " ")
        }
        if let brRe = try? NSRegularExpression(pattern: "(?i)<(br|/p|/div|/li|/tr|h[1-6])[^>]*>") {
            text = brRe.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text), withTemplate: "\n")
        }
        if let tagRe = try? NSRegularExpression(pattern: "<[^>]+>") {
            text = tagRe.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text), withTemplate: " ")
        }
        return text
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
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
