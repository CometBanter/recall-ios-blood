import Foundation

struct ParsedBlockIssue: Identifiable {
    let id = UUID()
    let questionNumber: Int
    let message: String
}

struct QuestionBlockParseResult {
    let validQuestions: [ExtractedQuestionJson]
    let issues: [ParsedBlockIssue]
}

enum QuestionBlockParser {
    static let aiPromptTemplate = """
    Convert these exam questions into Recall's plain-text quiz format.
    For every question, output strictly these lines (no markdown, no bullets, no numbering):

    Q: <question text>
    A: <correct answer>
    X: <wrong choice 1>
    X: <wrong choice 2>
    X: <wrong choice 3>
    W: <short one-sentence explanation>

    Rules:
    - For True/False questions, put A: True or A: False and one X: with the opposite.
    - Keep the exact original language of every question (including Arabic RTL if present).
    - Separate questions with a blank line.
    """

    static func parse(_ raw: String) -> QuestionBlockParseResult {
        if let fromBlood = parseWithBlood(raw) { return fromBlood }
        var valid: [ExtractedQuestionJson] = []
        var issues: [ParsedBlockIssue] = []
        var currentQ: String? = nil
        var answers: [String] = []
        var wrongs: [String] = []
        var why: String? = nil
        var seen = 0
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)

        func flush() {
            guard let qText = currentQ?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !qText.isEmpty else {
                return
            }
            seen += 1
            let cleanA = answers.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            let cleanX = wrongs.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            if cleanA.isEmpty {
                issues.append(ParsedBlockIssue(
                    questionNumber: seen,
                    message: "Question \(seen) has no A: line. Add the right answer, or delete it."
                ))
            } else if cleanX.isEmpty {
                issues.append(ParsedBlockIssue(
                    questionNumber: seen,
                    message: "Question \(seen) needs at least one X: wrong choice."
                ))
            } else {
                var choices: [String] = []
                for item in cleanA + cleanX {
                    if !choices.contains(item) { choices.append(item) }
                }
                let trimmedWhy = why?.trimmingCharacters(in: .whitespacesAndNewlines)
                valid.append(ExtractedQuestionJson(
                    index: valid.count + 1,
                    entryId: "entry.manual_\(nowMs)_\(valid.count + 1)",
                    question: qText,
                    type: QuestionType.multipleChoice.rawValue,
                    required: true,
                    choices: choices,
                    answers: cleanA,
                    answerStatus: AnswerStatus.found.rawValue,
                    answerSource: "manual",
                    feedback: (trimmedWhy?.isEmpty == false) ? trimmedWhy : nil
                ))
            }
            currentQ = nil
            answers.removeAll()
            wrongs.removeAll()
            why = nil
        }

        for rawLine in raw.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }
            let upper = line.uppercased()
            if upper.hasPrefix("Q:") {
                flush()
                currentQ = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
            } else if upper.hasPrefix("A:") {
                answers.append(String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces))
            } else if upper.hasPrefix("X:") {
                wrongs.append(String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces))
            } else if upper.hasPrefix("W:") {
                let t = String(line.dropFirst(2)).trimmingCharacters(in: .whitespaces)
                if let existing = why, !existing.isEmpty {
                    why = "\(existing) \(t)"
                } else {
                    why = t
                }
            } else if currentQ != nil && answers.isEmpty && wrongs.isEmpty {
                currentQ = "\(currentQ ?? "") \(line)"
            }
        }
        flush()

        return QuestionBlockParseResult(validQuestions: valid, issues: issues)
    }

    /// Parses the same Q/A/X/W format with the Blood core linked into the app.
    /// Returns nil when the native core is unavailable, so the Swift path below
    /// stays the safety net.
    private static func parseWithBlood(_ raw: String) -> QuestionBlockParseResult? {
        guard let json = BloodCore.parseBlocks(raw),
              let data = json.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let questionsJson = root["questions"] as? [[String: Any]],
              let issuesJson = root["issues"] as? [[String: Any]] else {
            return nil
        }
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        var valid: [ExtractedQuestionJson] = []
        for item in questionsJson {
            let question = (item["question"] as? String) ?? ""
            guard !question.isEmpty else { continue }
            let answers = (item["answers"] as? [String]) ?? []
            let wrong = (item["wrong"] as? [String]) ?? []
            var choices: [String] = []
            for choice in answers + wrong where !choices.contains(choice) {
                choices.append(choice)
            }
            let why = (item["why"] as? String) ?? ""
            valid.append(ExtractedQuestionJson(
                index: valid.count + 1,
                entryId: "entry.manual_\(nowMs)_\(valid.count + 1)",
                question: question,
                type: QuestionType.multipleChoice.rawValue,
                required: true,
                choices: choices,
                answers: answers,
                answerStatus: AnswerStatus.found.rawValue,
                answerSource: "manual",
                feedback: why.isEmpty ? nil : why
            ))
        }
        let issues: [ParsedBlockIssue] = issuesJson.map { item in
            ParsedBlockIssue(
                questionNumber: (item["number"] as? Int) ?? 0,
                message: (item["message"] as? String) ?? ""
            )
        }
        return QuestionBlockParseResult(validQuestions: valid, issues: issues)
    }

    static func buildExamFromQuestions(
        title: String,
        questions: [ExtractedQuestionJson],
        sourceLabel: String = "manual"
    ) -> ExtractedFormJson {
        let indexed = questions.enumerated().map { idx, q -> ExtractedQuestionJson in
            var copy = q
            copy.index = idx + 1
            return copy
        }
        let found = indexed.filter { !$0.answers.isEmpty }.count
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return ExtractedFormJson(
            title: trimmedTitle.isEmpty ? "Custom Exam" : trimmedTitle,
            description: "Created in Recall",
            sourceUrl: sourceLabel,
            extractedAt: ISO8601DateFormatter().string(from: Date()),
            junkAttemptSubmitted: false,
            answersReleased: found > 0,
            statusMessage: "\(found) of \(indexed.count) questions have answers saved.",
            totalQuestions: indexed.count,
            answersFound: found,
            questions: indexed
        )
    }
}
