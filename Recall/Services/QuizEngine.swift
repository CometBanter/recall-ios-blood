import Foundation

enum QuizEngine {
    static func isGradable(_ q: ExtractedQuestionJson) -> Bool {
        q.answers.contains { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    static func isMultiSelect(_ q: ExtractedQuestionJson) -> Bool {
        q.type == QuestionType.checkboxes.rawValue ||
            q.type == QuestionType.checkboxGrid.rawValue ||
            (!q.choices.isEmpty && q.answers.count > 1)
    }

    static func isChoiceBased(_ q: ExtractedQuestionJson) -> Bool {
        !q.choices.isEmpty &&
            q.type != QuestionType.shortAnswer.rawValue &&
            q.type != QuestionType.paragraph.rawValue &&
            q.type != QuestionType.date.rawValue &&
            q.type != QuestionType.time.rawValue
    }

    static func buildQuizItems(
        form: ExtractedFormJson,
        shuffleQuestions: Bool,
        shuffleChoices: Bool,
        includeUngraded: Bool,
        onlyIndices: Set<Int>? = nil
    ) -> [QuizQuestionItem] {
        var filtered = form.questions.filter { q in
            let subsetOk = onlyIndices?.contains(q.index) ?? true
            let gradeOk = includeUngraded || isGradable(q)
            return subsetOk && gradeOk
        }
        if shuffleQuestions { filtered.shuffle() }

        return filtered.map { q in
            var choices = q.choices
            let canShuffle = shuffleChoices &&
                choices.count > 1 &&
                q.type != QuestionType.linearScale.rawValue &&
                q.type != QuestionType.rating.rawValue
            if canShuffle { choices.shuffle() }
            return QuizQuestionItem(
                source: q,
                displayChoices: choices,
                isGradable: isGradable(q)
            )
        }
    }

    static func evaluateAnswer(_ item: QuizQuestionItem) -> Bool? {
        guard item.isGradable else { return nil }
        let expected = Set(item.source.answers.map(normalize).filter { !$0.isEmpty })
        guard !expected.isEmpty else { return nil }

        if isChoiceBased(item.source) {
            let picked = Set(item.userSelections.map(normalize).filter { !$0.isEmpty })
            return picked == expected
        } else {
            let typed = normalize(item.userTextAnswer)
            return !typed.isEmpty && expected.contains(typed)
        }
    }

    static func hasUserInput(_ item: QuizQuestionItem) -> Bool {
        if isChoiceBased(item.source) {
            return !item.userSelections.isEmpty
        }
        return !item.userTextAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func applyManualAnswers(
        payload: ExtractedFormJson,
        questionIndex: Int,
        newAnswers: [String]
    ) -> ExtractedFormJson {
        var cleaned: [String] = []
        for a in newAnswers {
            let t = a.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty && !cleaned.contains(t) { cleaned.append(t) }
        }
        var updated = payload
        for i in updated.questions.indices {
            guard updated.questions[i].index == questionIndex else { continue }
            if !cleaned.isEmpty {
                updated.questions[i].answers = cleaned
                updated.questions[i].answerStatus = AnswerStatus.found.rawValue
                updated.questions[i].answerSource = "manual"
            } else {
                updated.questions[i].answers = []
                updated.questions[i].answerStatus = AnswerStatus.notReleased.rawValue
                updated.questions[i].answerSource = nil
            }
        }
        let found = updated.questions.filter { $0.answerStatus == AnswerStatus.found.rawValue && !$0.answers.isEmpty }.count
        let total = updated.questions.count
        updated.answersFound = found
        updated.totalQuestions = total
        if found == total && total > 0 {
            updated.statusMessage = "All \(found) answers ready for offline practice."
        } else if found > 0 {
            updated.statusMessage = "\(found) of \(total) questions have answers saved."
        } else {
            updated.statusMessage = "No answers saved yet. Tap any question to add one manually."
        }
        return updated
    }

    static func normalize(_ value: String) -> String {
        value.components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
            .lowercased()
    }
}
