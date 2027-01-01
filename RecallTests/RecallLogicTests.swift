import XCTest
@testable import Recall

final class RecallLogicTests: XCTestCase {
    func testUrlValidatorAcceptsGoogleFormsAndShortLinks() {
        XCTAssertTrue(GoogleFormsUrlValidator.isValidGoogleFormUrl("https://docs.google.com/forms/d/e/1FAIpQLSf123/viewform"))
        XCTAssertTrue(GoogleFormsUrlValidator.isValidGoogleFormUrl("forms.gle/AbCdEf123"))
        XCTAssertFalse(GoogleFormsUrlValidator.isValidGoogleFormUrl("https://example.com/quiz"))
        XCTAssertFalse(GoogleFormsUrlValidator.isValidGoogleFormUrl("https://forms.gle/"))
        XCTAssertEqual(
            GoogleFormsUrlValidator.toFormResponseUrl("https://docs.google.com/forms/d/e/abc/viewform?usp=sf_link"),
            "https://docs.google.com/forms/d/e/abc/formResponse"
        )
    }

    func testQuestionBlockParserParsesValidAndReportsIssues() {
        let input = """
        Q: What is the capital of France?
        A: Paris
        X: London
        X: Berlin
        W: Paris has been the capital since the 10th century.

        Q: Missing answer question
        X: Something
        """
        let result = QuestionBlockParser.parse(input)
        XCTAssertEqual(result.validQuestions.count, 1)
        XCTAssertEqual(result.validQuestions.first?.answers, ["Paris"])
        XCTAssertEqual(result.validQuestions.first?.choices.count, 3)
        XCTAssertEqual(result.issues.count, 1)
        XCTAssertEqual(result.issues.first?.questionNumber, 2)
    }

    func testQuizEngineEvaluatesChoiceAndShortAnswer() {
        let mc = ExtractedQuestionJson(
            index: 1,
            entryId: "entry.1",
            question: "2 + 2?",
            type: QuestionType.multipleChoice.rawValue,
            required: true,
            choices: ["3", "4", "5"],
            answers: ["4"],
            answerStatus: AnswerStatus.found.rawValue
        )
        var item = QuizQuestionItem(source: mc, displayChoices: mc.choices, isGradable: true)
        item.userSelections = ["4"]
        XCTAssertEqual(QuizEngine.evaluateAnswer(item), true)
        item.userSelections = ["3"]
        XCTAssertEqual(QuizEngine.evaluateAnswer(item), false)

        let sa = ExtractedQuestionJson(
            index: 2,
            entryId: "entry.2",
            question: "Planet closest to Sun?",
            type: QuestionType.shortAnswer.rawValue,
            required: true,
            choices: [],
            answers: ["Mercury"],
            answerStatus: AnswerStatus.found.rawValue
        )
        var saItem = QuizQuestionItem(source: sa, displayChoices: [], isGradable: true)
        saItem.userTextAnswer = "  mercury "
        XCTAssertEqual(QuizEngine.evaluateAnswer(saItem), true)
    }

    func testBidiHelperDetectsArabicAndNormalizesDigits() {
        XCTAssertTrue(BidiHelper.isRtlText("ما هي عاصمة مصر؟"))
        XCTAssertFalse(BidiHelper.isRtlText("What is the capital of Egypt?"))
        XCTAssertEqual(BidiHelper.normalizeArabicDigits("١٠/٢٠"), "10/20")
        XCTAssertEqual(BidiHelper.arabicChoiceLetter(0), "أ")
        XCTAssertEqual(BidiHelper.arabicChoiceLetter(1), "ب")
    }

    func testExamHtmlGeneratorProducesOfflineStandaloneHtmlWithoutHosting() {
        let q = ExtractedQuestionJson(
            index: 1,
            entryId: "entry.1",
            question: "Test?",
            type: QuestionType.multipleChoice.rawValue,
            required: true,
            choices: ["Yes", "No"],
            answers: ["Yes"],
            answerStatus: AnswerStatus.found.rawValue
        )
        let form = QuestionBlockParser.buildExamFromQuestions(title: "Sample Exam", questions: [q])
        let html = ExamHtmlGenerator.generate(payload: form)
        XCTAssertTrue(html.contains("<!DOCTYPE html>"))
        XCTAssertTrue(html.contains("Sample Exam"))
        XCTAssertFalse(html.contains("/api/progress"))
        XCTAssertFalse(html.contains("fetch("))
        XCTAssertFalse(html.contains("XMLHttpRequest"))
        XCTAssertFalse(html.contains("WebSocket"))
    }

    // MARK: - Score page parsing (parity with Android)

    private func field(_ title: String, choices: [String] = [], type: QuestionType = .multipleChoice) -> ParsedField {
        ParsedField(
            itemId: 1,
            entryId: 1,
            title: title,
            description: nil,
            type: type,
            required: true,
            choices: choices,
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

    func testScorePageReadsAriaPointsHeadingAnswersAndFeedback() {
        let html = """
        <html><body>
        <div>Total points 2 / 2</div>
        <div role="listitem">
          <div class="q">What is 2 + 2?</div>
          <div aria-label="1 out of 1 points">1 / 1</div>
          <div>Correct answer</div>
          <div>4</div>
          <div>Feedback</div>
          <div>Basic addition.</div>
        </div>
        <div role="listitem">
          <div class="q">Capital of France?</div>
          <div aria-label="1 out of 1 points">1 / 1</div>
          <div>Correct answer: Paris</div>
        </div>
        </body></html>
        """
        let fields = [field("What is 2 + 2?", choices: ["3", "4"]), field("Capital of France?", choices: ["Paris", "London"])]
        let parsed = GoogleFormsScoreParser.parseViewScorePage(html: html, fields: fields)
        XCTAssertEqual(parsed.scoreSummary, "2 / 2")
        XCTAssertEqual(parsed.questionScores.count, 2)
        XCTAssertEqual(parsed.questionScores[0].explicitCorrectAnswers, ["4"])
        XCTAssertEqual(parsed.questionScores[0].feedback, "Basic addition.")
        XCTAssertTrue(parsed.questionScores[0].isMarkedCorrect)
        XCTAssertEqual(parsed.questionScores[1].explicitCorrectAnswers, ["Paris"])
    }

    func testScorePageReadsArabicMarkersAndDigits() {
        let html = """
        <html><body>
        <div>إجمالي النقاط ١ / ٢</div>
        <div>ما هي عاصمة مصر؟</div>
        <div aria-label="١ من ١ نقطة">١ / ١</div>
        <div>الإجابة الصحيحة</div>
        <div>القاهرة</div>
        </body></html>
        """
        let parsed = GoogleFormsScoreParser.parseViewScorePage(html: html, fields: [field("ما هي عاصمة مصر؟")])
        XCTAssertEqual(parsed.scoreSummary, "1 / 2")
        XCTAssertEqual(parsed.questionScores.first?.explicitCorrectAnswers, ["القاهرة"])
        XCTAssertEqual(parsed.questionScores.first?.isMarkedCorrect, true)
    }

    func testScorePageFallsBackToListItemsWhenTitleIsSplitByTags() {
        let html = """
        <html><body>
        <div role="listitem">
          <div>What is the capital of <b>France</b>?</div>
          <div aria-label="1 out of 1 points">1 / 1</div>
          <div>Correct answer</div>
          <div>Paris</div>
        </div>
        </body></html>
        """
        let parsed = GoogleFormsScoreParser.parseViewScorePage(
            html: html,
            fields: [field("What is the capital of France?")]
        )
        XCTAssertEqual(parsed.questionScores.first?.explicitCorrectAnswers, ["Paris"])
    }

    func testPlainTextPassIsUsedWhenHtmlHasNothing() {
        let text = """
        What is 2 + 2?
        1 / 1
        Correct answer
        4
        Capital of France?
        1 / 1
        Correct answers
        Paris
        """
        let fields = [field("What is 2 + 2?"), field("Capital of France?")]
        let parsed = GoogleFormsScoreParser.parseViewScoreTextOrHtml(html: "", plainText: text, fields: fields)
        XCTAssertEqual(parsed.questionScores[0].explicitCorrectAnswers, ["4"])
        XCTAssertEqual(parsed.questionScores[1].explicitCorrectAnswers, ["Paris"])
    }

    func testResponsePageResolvesRelativeViewScoreLink() {
        let html = #"<a href="/forms/d/e/ABC123/viewscore?viewscore=XYZ&amp;hl=en">View score</a>"#
        let parsed = GoogleFormsScoreParser.parseFormResponsePage(
            html: html,
            finalUrl: "https://docs.google.com/forms/d/e/ABC123/formResponse"
        )
        XCTAssertTrue(parsed.submittedSuccessfully)
        XCTAssertEqual(
            parsed.viewScoreUrl,
            "https://docs.google.com/forms/d/e/ABC123/viewscore?viewscore=XYZ&hl=en"
        )
    }

    // MARK: - Form structure parsing

    func testHtmlParserReadsEmailValidationChoicesAndTitle() {
        let json = #"[null,["",[[101,"Your email",null,0,[[201,null,null,null,[[2,102]]]]],[102,"Capital of France?",null,2,[[202,[["Paris",null,null,null,0],["London",null,null,null,0]],1]]]],null,null,null,null,null,null,"Test Form",null,[null,null,null,null,null,null,1]]]"#
        let html = "var FB_PUBLIC_LOAD_DATA_ = \(json);"
        let outcome = GoogleFormsHtmlParser.parseViewForm(
            html: html,
            finalUrl: "https://docs.google.com/forms/d/e/TEST/viewform"
        )
        XCTAssertNotNil(outcome.form)
        let form = outcome.form!
        XCTAssertEqual(form.title, "Test Form")
        XCTAssertEqual(form.fields.count, 2)
        XCTAssertTrue(form.fields[0].isEmailField)
        XCTAssertEqual(form.fields[1].choices, ["Paris", "London"])
        XCTAssertTrue(form.fields[1].required)
        XCTAssertTrue(form.fields.contains { $0.isEmailField })
    }

    func testHtmlParserReportsClosedForm() {
        let outcome = GoogleFormsHtmlParser.parseViewForm(
            html: "<html><body>This form is no longer accepting responses</body></html>",
            finalUrl: "https://docs.google.com/forms/d/e/TEST/viewform"
        )
        XCTAssertNil(outcome.form)
        XCTAssertEqual(outcome.errorTitle, "Form is closed")
    }

    // MARK: - Persistence

    func testLearnedAnswersSurviveAStoreReload() {
        let storage = RecallStorage()
        var store = RecallStoreData()
        let question = ExtractedQuestionJson(
            index: 1,
            entryId: "entry.1",
            question: "2 + 2?",
            type: QuestionType.multipleChoice.rawValue,
            required: true,
            choices: ["3", "4"],
            answers: ["4"],
            answerStatus: AnswerStatus.found.rawValue
        )
        let payload = ExtractedFormJson(
            title: "Persistence Probe",
            sourceUrl: "https://docs.google.com/forms/d/e/PERSIST/viewform",
            extractedAt: "2026-12-31T00:00:00Z",
            junkAttemptSubmitted: true,
            answersReleased: true,
            statusMessage: "Learned 1 of 1 answers.",
            totalQuestions: 1,
            answersFound: 1,
            questions: [question]
        )
        let result = ExtractedFormResult(
            payload: payload,
            formattedJson: payload.toPrettyJson(),
            suggestedFileName: "persistence_probe.json",
            extractedAtEpochMs: 1
        )
        let id = storage.upsertResult(&store, result: result, existingId: nil)

        let reloaded = RecallStorage().loadStore()
        let saved = reloaded.exams.first { $0.id == id }
        XCTAssertNotNil(saved)
        XCTAssertEqual(saved?.answersFound, 1)
        let decoded = saved.flatMap { RecallStorage.toExtractedResult($0) }
        XCTAssertEqual(decoded?.payload.questions.first?.answers, ["4"])
    }
}
