import SwiftUI
import UIKit

enum LibrarySort: String, CaseIterable, Identifiable {
    case recent, name, score
    var id: String { rawValue }
}

@MainActor
final class RecallStore: ObservableObject {
    private let storage = RecallStorage()
    private let extractor = GoogleFormsExtractor()

    @Published var settings: AppSettings
    @Published var store: RecallStoreData
    @Published var activeTab: PrimaryTab = .library
    @Published var path: [AppScreen] = []

    // Library filters
    @Published var librarySearch: String = ""
    @Published var librarySort: LibrarySort = .recent
    @Published var missedOnlyFilter: Bool = false

    // Active exam / extraction result
    @Published var activeResult: ExtractedFormResult? = nil
    @Published var editingExamId: Int64? = nil
    @Published var isReadOnlyReview: Bool = false

    // Google Forms wizard state
    @Published var urlInput: String = ""
    @Published var fallbackEmail: String = ""
    @Published var submitJunkAttempt: Bool = true
    @Published var wizardStep: WizardStep = .linkInput
    @Published var isWizardBusy: Bool = false
    @Published var wizardStage: ExtractionStage = .fetchingForm
    @Published var wizardErrorTitle: String? = nil
    @Published var wizardErrorMessage: String? = nil
    @Published var fetchedBundle: FetchedFormBundle? = nil
    @Published var scoreContext: ScorePageContext? = nil
    @Published var liveLearnedItems: [LearnedLiveItem] = []
    @Published var liveMatchedCount: Int = 0
    @Published var liveTotalCount: Int = 0
    @Published var returnToExamDetailAfterScoreBrowser: Bool = false

    // Quiz state
    @Published var quizState = QuizSessionState()
    @Published var lastRunScorePct: Int = 0
    @Published var lastRunIsPersonalBest: Bool = false
    @Published var lastRunMissedItems: [QuizQuestionItem] = []

    // Toast feedback
    @Published var toastMessage: String? = nil
    private var toastTask: Task<Void, Never>? = nil

    // Shared export file cache
    private let exportDirectory: URL

    init() {
        let loaded = storage.loadSettings()
        self.settings = loaded
        self.store = storage.loadStore()
        RecallType.scale = CGFloat(loaded.fontScale ?? 1.0)
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("recall_exports", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.exportDirectory = dir
    }

    var strings: RecallStrings {
        RecallStrings.resolve(languageCode: settings.languageCode)
    }

    var activeExamEntity: FormExportEntity? {
        guard let id = editingExamId else { return nil }
        return store.exams.first { $0.id == id }
    }

    var filteredExams: [FormExportEntity] {
        var list = store.exams
        let query = librarySearch.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !query.isEmpty {
            list = list.filter { $0.title.lowercased().contains(query) }
        }
        if missedOnlyFilter {
            list = list.filter { !$0.missedIndices.isEmpty }
        }
        switch librarySort {
        case .recent:
            list.sort {
                let a = max($0.lastAttemptEpochMs ?? 0, $0.extractedAtEpochMs)
                let b = max($1.lastAttemptEpochMs ?? 0, $1.extractedAtEpochMs)
                return a > b
            }
        case .name:
            list.sort { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .score:
            list.sort { ($0.bestScorePct ?? -1) > ($1.bestScorePct ?? -1) }
        }
        return list
    }

    var resumeExam: FormExportEntity? {
        store.exams.first { $0.lastResumeIndex > 0 && $0.lastResumeIndex < $0.totalQuestions }
    }

    var totalQuestionsCount: Int {
        store.exams.reduce(0) { $0 + $1.totalQuestions }
    }

    var overallAccuracyPct: Int? {
        guard !store.attempts.isEmpty else { return nil }
        let total = store.attempts.reduce(0) { $0 + $1.scorePct }
        return total / store.attempts.count
    }

    // MARK: - Settings

    func updateSettings(_ transform: (inout AppSettings) -> Void) {
        transform(&settings)
        RecallType.scale = CGFloat(settings.fontScale ?? 1.0)
        storage.saveSettings(settings)
    }

    func completeOnboarding() {
        updateSettings { $0.onboardingSeen = true }
        RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
    }

    // MARK: - Navigation

    func push(_ screen: AppScreen) {
        path.append(screen)
    }

    func pop() {
        if !path.isEmpty { path.removeLast() }
    }

    func popToRoot() {
        path.removeAll()
    }

    func switchTab(_ tab: PrimaryTab) {
        activeTab = tab
        path.removeAll()
        RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
    }

    func showToast(_ message: String) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            toastMessage = message
        }
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_600_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.2)) {
                self?.toastMessage = nil
            }
        }
    }

    // MARK: - Import & Wizard

    func startGoogleFormImport() {
        wizardStep = .linkInput
        wizardErrorTitle = nil
        wizardErrorMessage = nil
        isWizardBusy = false
        fetchedBundle = nil
        scoreContext = nil
        liveLearnedItems = []
        liveMatchedCount = 0
        liveTotalCount = 0
        editingExamId = nil
        returnToExamDetailAfterScoreBrowser = false
        push(.importWizard)
    }

    func pasteUrlFromClipboard() {
        if let text = UIPasteboard.general.string {
            urlInput = text.trimmingCharacters(in: .whitespacesAndNewlines)
            RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
        }
    }

    func fetchFormStructure() async {
        let trimmed = urlInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            wizardErrorTitle = "Paste a link first"
            wizardErrorMessage = "Enter a public docs.google.com/forms or forms.gle link."
            return
        }
        wizardErrorTitle = nil
        wizardErrorMessage = nil
        wizardStage = .fetchingForm
        isWizardBusy = true
        let outcome = await extractor.fetchFormReadOnly(rawUrl: trimmed)
        isWizardBusy = false
        switch outcome {
        case .success(let bundle):
            fetchedBundle = bundle
            liveTotalCount = bundle.form.fields.count
            wizardStep = .whatWeFound
            RecallHaptics.success(enabled: settings.hapticsEnabled)
        case .failure(let title, let message):
            wizardErrorTitle = title
            wizardErrorMessage = message
            RecallHaptics.errorBuzz(enabled: settings.hapticsEnabled)
        }
    }

    /// The primary import path, matching the Android app: paste a link, tap once,
    /// and the app fetches the form, submits one junk attempt and learns every
    /// released answer on its own. No method picker, no extra steps.
    func startDirectImport() async {
        let trimmed = urlInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            wizardErrorTitle = "Paste a link first"
            wizardErrorMessage = "Enter a public docs.google.com/forms or forms.gle link."
            return
        }
        guard !isWizardBusy else { return }

        wizardErrorTitle = nil
        wizardErrorMessage = nil
        wizardStage = .fetchingForm
        wizardStep = .liveLearning
        isWizardBusy = true
        liveLearnedItems = []
        liveMatchedCount = 0
        liveTotalCount = 0

        let outcome = await extractor.fetchFormReadOnly(rawUrl: trimmed)
        guard case .success(let bundle) = outcome else {
            if case .failure(let title, let message) = outcome {
                wizardErrorTitle = title
                wizardErrorMessage = message
            }
            isWizardBusy = false
            wizardStep = .linkInput
            RecallHaptics.errorBuzz(enabled: settings.hapticsEnabled)
            return
        }

        fetchedBundle = bundle
        liveTotalCount = bundle.form.fields.count

        let signInPassed = bundle.safetyReport.rules.first { $0.id == "no_signin" }?.passed ?? true
        let requiresEmail = bundle.form.metadata.requiresEmailCollection ||
            bundle.form.fields.contains { $0.isEmailField }
        let email = fallbackEmail.trimmingCharacters(in: .whitespacesAndNewlines)
        let emailValid = email.range(of: #"^[^@\s]+@[^@\s]+\.[^@\s]+$"#, options: .regularExpression) != nil

        // Same three stops as Android: no junk attempt, sign-in required, or a form
        // that collects emails without one entered yet.
        if !submitJunkAttempt {
            isWizardBusy = false
            saveStructureOnlyAndReview()
            return
        }
        if signInPassed == false || (requiresEmail && !emailValid) {
            isWizardBusy = false
            wizardStep = .safetyCheck
            return
        }

        await runAutoLearn(bundle: bundle)
    }

    /// Runs the junk attempt + score-page learning for an already fetched form and
    /// saves the learned result before opening Review.
    private func runAutoLearn(bundle: FetchedFormBundle) async {
        wizardStep = .liveLearning
        wizardStage = .submittingAttempt
        liveLearnedItems = []
        liveMatchedCount = 0
        liveTotalCount = bundle.form.fields.count
        isWizardBusy = true

        let result = await extractor.submitAndLearnFromBundle(
            bundle: bundle,
            fallbackEmail: fallbackEmail,
            onScoreContextReady: { [weak self] ctx in
                self?.scoreContext = ctx
            },
            onStageChange: { [weak self] stage, matched, total, items in
                self?.wizardStage = stage
                self?.liveMatchedCount = matched
                self?.liveTotalCount = total
                self?.liveLearnedItems = items
            }
        )

        isWizardBusy = false
        // Re-importing the same form updates that exam instead of piling up copies.
        let matchingExamId = store.exams.first(where: {
            !result.payload.sourceUrl.isEmpty && $0.sourceUrl == result.payload.sourceUrl
        })?.id
        let existing: Int64? = editingExamId ?? matchingExamId
        let savedId = storage.upsertResult(&store, result: result, existingId: existing)
        editingExamId = savedId
        activeResult = result
        isReadOnlyReview = false
        if result.payload.answersFound > 0 {
            RecallHaptics.success(enabled: settings.hapticsEnabled)
        }
        push(.reviewAnswers)
    }

    /// Saves whatever is on screen right now (including every learned answer) and
    /// closes the review. This is what the "Save exam" button uses; the old button
    /// rebuilt the exam from the bare form structure and dropped the answers.
    func saveCurrentExam() {
        guard let current = activeResult else { return }
        let id = storage.upsertResult(&store, result: current, existingId: editingExamId)
        editingExamId = id
        updateSettings { $0.onboardingSeen = true }
        RecallHaptics.success(enabled: settings.hapticsEnabled)
        showToast("Saved \"\(current.payload.title)\" offline")
        activeTab = .library
        path = [.examDetail]
    }

    func saveStructureOnlyAndReview() {
        guard let bundle = fetchedBundle else { return }
        let res = extractor.buildStructureOnlyResult(bundle.form)
        let id = storage.upsertResult(&store, result: res, existingId: editingExamId)
        editingExamId = id
        activeResult = res
        isReadOnlyReview = false
        push(.reviewAnswers)
    }

    func startAutoLearn() async {
        guard let bundle = fetchedBundle else { return }
        wizardErrorTitle = nil
        wizardErrorMessage = nil
        await runAutoLearn(bundle: bundle)
    }

    func openScoreBrowser(fromExamDetail: Bool) {
        returnToExamDetailAfterScoreBrowser = fromExamDetail
        push(.scoreBrowser)
    }

    func applyScoreBrowserPage(html: String, plainText: String) {
        if let bundle = fetchedBundle {
            let res = extractor.applyPastedResultsPage(
                form: bundle.form,
                pastedHtml: html,
                plainText: plainText,
                junkSubmitted: activeResult?.payload.junkAttemptSubmitted ?? false
            )
            let savedId = storage.upsertResult(&store, result: res, existingId: editingExamId)
            editingExamId = savedId
            activeResult = res
            let found = res.payload.answersFound
            showToast(found > 0 ? "Read \(found) answers from page" : "No explicit answers detected")
            RecallHaptics.success(enabled: settings.hapticsEnabled)
            if returnToExamDetailAfterScoreBrowser {
                pop()
            } else {
                isReadOnlyReview = false
                push(.reviewAnswers)
            }
            return
        }

        // If reopened from an existing saved exam without fetchedBundle, match against existing questions
        guard let current = activeResult else {
            showToast("Open an exam first")
            return
        }
        let fakeFields = current.payload.questions.enumerated().map { idx, q in
            ParsedField(
                itemId: Int64(idx + 1),
                entryId: Int64(idx + 1),
                title: q.question,
                description: q.description,
                type: QuestionType(rawValue: q.type) ?? .multipleChoice,
                required: q.required,
                choices: q.choices,
                hasOtherOption: false,
                gridRows: [],
                isEmailField: false,
                isNumberField: false,
                isUrlField: false,
                isCheckboxGrid: false,
                pageIndex: 0,
                maxScale: 5
            )
        }
        let parsed = GoogleFormsScoreParser.parseViewScoreTextOrHtml(
            html: html,
            plainText: plainText,
            fields: fakeFields
        )
        var updatedPayload = current.payload
        var matched = 0
        for i in updatedPayload.questions.indices {
            guard i < parsed.questionScores.count else { continue }
            let explicit = parsed.questionScores[i].explicitCorrectAnswers
            if !explicit.isEmpty {
                updatedPayload.questions[i].answers = explicit
                updatedPayload.questions[i].answerStatus = AnswerStatus.found.rawValue
                updatedPayload.questions[i].answerSource = "viewscore_correct_answer"
                matched += 1
            }
        }
        updatedPayload.answersFound = updatedPayload.questions.filter { !$0.answers.isEmpty }.count
        updatedPayload.totalQuestions = updatedPayload.questions.count
        updatedPayload.statusMessage = matched > 0
            ? "Updated \(matched) answers from score page."
            : "Could not detect explicit answer blocks on this page."
        let updated = ExtractedFormResult(
            payload: updatedPayload,
            formattedJson: updatedPayload.toPrettyJson(),
            suggestedFileName: current.suggestedFileName,
            extractedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000)
        )
        let savedId = storage.upsertResult(&store, result: updated, existingId: editingExamId)
        editingExamId = savedId
        activeResult = updated
        showToast(matched > 0 ? "Updated \(matched) answers" : "No explicit answers found")
        pop()
    }

    func applyPastedResults(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            showToast("Paste the results page text first")
            return
        }
        let looksLikeHtml = trimmed.contains("<") && trimmed.contains(">")
        applyScoreBrowserPage(
            html: looksLikeHtml ? trimmed : "",
            plainText: looksLikeHtml ? "" : trimmed
        )
    }

    func saveCustomExam(title: String, questions: [ExtractedQuestionJson], sourceLabel: String) {
        let payload = QuestionBlockParser.buildExamFromQuestions(
            title: title,
            questions: questions,
            sourceLabel: sourceLabel
        )
        let res = ExtractedFormResult(
            payload: payload,
            formattedJson: payload.toPrettyJson(),
            suggestedFileName: GoogleFormsUrlValidator.sanitizeFileName(payload.title),
            extractedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000)
        )
        let id = storage.upsertResult(&store, result: res, existingId: nil)
        editingExamId = id
        activeResult = res
        isReadOnlyReview = false
        RecallHaptics.success(enabled: settings.hapticsEnabled)
        showToast("Saved \(questions.count) questions")
        path = [.examDetail]
        activeTab = .library
    }

    func appendSingleQuestion(_ question: ExtractedQuestionJson, newExamTitle: String) {
        if let current = activeResult, editingExamId != nil {
            var updated = current.payload
            var q = question
            q.index = updated.questions.count + 1
            updated.questions.append(q)
            updated.totalQuestions = updated.questions.count
            updated.answersFound = updated.questions.filter { !$0.answers.isEmpty }.count
            let res = ExtractedFormResult(
                payload: updated,
                formattedJson: updated.toPrettyJson(),
                suggestedFileName: current.suggestedFileName,
                extractedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000)
            )
            _ = storage.upsertResult(&store, result: res, existingId: editingExamId)
            activeResult = res
            showToast("Question added")
            pop()
        } else {
            saveCustomExam(title: newExamTitle, questions: [question], sourceLabel: "manual")
        }
    }

    func copyAiPrompt() {
        UIPasteboard.general.string = QuestionBlockParser.aiPromptTemplate
        RecallHaptics.success(enabled: settings.hapticsEnabled)
        showToast("AI prompt copied")
    }

    func importJsonFile(url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }

        guard let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(ExtractedFormJson.self, from: data),
              !payload.questions.isEmpty else {
            showToast("Could not read valid Recall JSON")
            RecallHaptics.errorBuzz(enabled: settings.hapticsEnabled)
            return
        }
        let res = ExtractedFormResult(
            payload: payload,
            formattedJson: payload.toPrettyJson(),
            suggestedFileName: GoogleFormsUrlValidator.sanitizeFileName(payload.title),
            extractedAtEpochMs: Int64(Date().timeIntervalSince1970 * 1000)
        )
        let id = storage.upsertResult(&store, result: res, existingId: nil)
        editingExamId = id
        activeResult = res
        settings.onboardingSeen = true
        storage.saveSettings(settings)
        RecallHaptics.success(enabled: settings.hapticsEnabled)
        showToast("Imported \"\(payload.title)\"")
        activeTab = .library
        path = [.examDetail]
    }

    // MARK: - Exam Management

    func openExam(_ entity: FormExportEntity) {
        guard let res = RecallStorage.toExtractedResult(entity) else {
            showToast("Exam file could not be decoded")
            return
        }
        editingExamId = entity.id
        activeResult = res
        fetchedBundle = nil
        scoreContext = nil
        push(.examDetail)
    }

    func updateManualAnswer(questionIndex: Int, newAnswers: [String]) {
        guard let current = activeResult else { return }
        let updatedPayload = QuizEngine.applyManualAnswers(
            payload: current.payload,
            questionIndex: questionIndex,
            newAnswers: newAnswers
        )
        let res = ExtractedFormResult(
            payload: updatedPayload,
            formattedJson: updatedPayload.toPrettyJson(),
            suggestedFileName: current.suggestedFileName,
            extractedAtEpochMs: current.extractedAtEpochMs
        )
        let id = storage.upsertResult(&store, result: res, existingId: editingExamId)
        editingExamId = id
        activeResult = res
        RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
    }

    func deleteExam(_ id: Int64) {
        store.exams.removeAll { $0.id == id }
        store.attempts.removeAll { $0.examId == id }
        storage.saveStore(store)
        if editingExamId == id {
            editingExamId = nil
            activeResult = nil
            path.removeAll()
        }
        showToast("Exam deleted")
    }

    func clearAllData() {
        store = RecallStoreData()
        storage.saveStore(store)
        editingExamId = nil
        activeResult = nil
        path.removeAll()
        showToast("All exams cleared")
    }

    // MARK: - Export URLs

    func exportJsonUrl(for result: ExtractedFormResult) -> URL? {
        let url = exportDirectory.appendingPathComponent(result.suggestedFileName)
        guard let data = result.formattedJson.data(using: .utf8) else { return nil }
        try? data.write(to: url, options: [.atomic])
        return url
    }

    func exportHtmlUrl(for result: ExtractedFormResult) -> URL? {
        let html = ExamHtmlGenerator.generate(payload: result.payload)
        let baseName = result.suggestedFileName.replacingOccurrences(of: ".json", with: "")
        let url = exportDirectory.appendingPathComponent("\(baseName).html")
        guard let data = html.data(using: .utf8) else { return nil }
        try? data.write(to: url, options: [.atomic])
        return url
    }

    func exportAllJsonUrl() -> URL? {
        let url = exportDirectory.appendingPathComponent("recall_backup_all.json")
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(store.exams) else { return nil }
        try? data.write(to: url, options: [.atomic])
        return url
    }

    // MARK: - Quiz Engine

    func startQuiz(
        onlyMissed: Bool = false,
        customIndices: Set<Int>? = nil,
        resumeIndex: Int = 0
    ) {
        guard let result = activeResult else { return }
        let missedSet: Set<Int>?
        if let customIndices {
            missedSet = customIndices
        } else if onlyMissed, let entity = activeExamEntity, !entity.missedIndices.isEmpty {
            missedSet = Set(entity.missedIndices)
        } else {
            missedSet = nil
        }

        let items = QuizEngine.buildQuizItems(
            form: result.payload,
            shuffleQuestions: missedSet == nil && resumeIndex == 0 && quizState.shuffleQuestions,
            shuffleChoices: quizState.shuffleChoices,
            includeUngraded: quizState.includeUngraded,
            onlyIndices: missedSet
        )
        guard !items.isEmpty else {
            showToast("No questions match the current options")
            return
        }

        let clampedStart = min(max(0, resumeIndex), max(0, items.count - 1))
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        quizState = QuizSessionState(
            phase: .inProgress,
            quizTitle: result.payload.title,
            shuffleQuestions: quizState.shuffleQuestions,
            shuffleChoices: quizState.shuffleChoices,
            includeUngraded: quizState.includeUngraded,
            items: items,
            currentIndex: clampedStart,
            startedAtMs: nowMs,
            finishedAtMs: 0
        )
        RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
        push(.quizRunner)
    }

    func toggleChoice(_ choice: String) {
        guard quizState.currentIndex < quizState.items.count else { return }
        var item = quizState.items[quizState.currentIndex]
        guard !item.isChecked else { return }
        if QuizEngine.isMultiSelect(item.source) {
            if let idx = item.userSelections.firstIndex(of: choice) {
                item.userSelections.remove(at: idx)
            } else {
                item.userSelections.append(choice)
            }
        } else {
            item.userSelections = [choice]
        }
        quizState.items[quizState.currentIndex] = item
        RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
    }

    func updateShortAnswer(_ text: String) {
        guard quizState.currentIndex < quizState.items.count else { return }
        guard !quizState.items[quizState.currentIndex].isChecked else { return }
        quizState.items[quizState.currentIndex].userTextAnswer = text
    }

    func checkCurrentQuestion(giveUp: Bool = false) {
        guard quizState.currentIndex < quizState.items.count else { return }
        var item = quizState.items[quizState.currentIndex]
        guard !item.isChecked else { return }
        if giveUp {
            item.userSelections = []
            item.userTextAnswer = ""
            item.isCorrect = item.isGradable ? false : nil
        } else {
            item.isCorrect = QuizEngine.evaluateAnswer(item)
        }
        item.isChecked = true
        quizState.items[quizState.currentIndex] = item

        if settings.showAnswerImmediately {
            if item.isCorrect == true {
                RecallHaptics.success(enabled: settings.hapticsEnabled)
            } else if item.isGradable && item.isCorrect == false {
                RecallHaptics.errorBuzz(enabled: settings.hapticsEnabled)
            }
        } else {
            RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
        }
    }

    func advanceQuiz() {
        let next = quizState.currentIndex + 1
        if next >= quizState.items.count {
            finishQuiz()
        } else {
            quizState.currentIndex = next
            saveResumeIndex(next)
            RecallHaptics.lightTap(enabled: settings.hapticsEnabled)
        }
    }

    func goBackQuiz() {
        guard quizState.currentIndex > 0 else { return }
        quizState.currentIndex -= 1
    }

    func pauseAndExitQuiz() {
        saveResumeIndex(quizState.currentIndex)
        pop()
    }

    private func saveResumeIndex(_ index: Int) {
        guard let id = editingExamId,
              let idx = store.exams.firstIndex(where: { $0.id == id }) else { return }
        store.exams[idx].lastResumeIndex = index
        storage.saveStore(store)
    }

    func finishQuiz() {
        // Grade any unchecked items
        for i in quizState.items.indices {
            if !quizState.items[i].isChecked {
                quizState.items[i].isCorrect = QuizEngine.evaluateAnswer(quizState.items[i])
                quizState.items[i].isChecked = true
            }
        }
        quizState.finishedAtMs = Int64(Date().timeIntervalSince1970 * 1000)
        quizState.phase = .summary

        let gradable = quizState.gradableCount
        let correct = quizState.correctCount
        let pct = gradable > 0 ? Int((Double(correct) / Double(gradable) * 100.0).rounded()) : 0
        let missedItems = quizState.items.filter { $0.isGradable && $0.isCorrect != true }
        let missedIndices = missedItems.map { $0.source.index }

        let prevBest = activeExamEntity?.bestScorePct
        lastRunScorePct = pct
        lastRunIsPersonalBest = gradable > 0 && (prevBest == nil || pct > (prevBest ?? 0))
        lastRunMissedItems = missedItems

        if let id = editingExamId {
            storage.recordAttempt(
                &store,
                examId: id,
                examTitle: quizState.quizTitle,
                scorePct: pct,
                correctCount: correct,
                totalGradable: gradable,
                wrongCount: missedItems.count,
                elapsedSeconds: quizState.elapsedSeconds,
                missedIndices: missedIndices
            )
        }

        RecallHaptics.success(enabled: settings.hapticsEnabled)
        if let top = path.last, top == .quizRunner {
            path.removeLast()
        }
        push(.quizResults)
    }
}
