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
}
