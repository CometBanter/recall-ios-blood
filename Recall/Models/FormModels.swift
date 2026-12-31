import Foundation

enum QuestionType: String, Codable, CaseIterable {
    case shortAnswer = "short_answer"
    case paragraph = "paragraph"
    case multipleChoice = "multiple_choice"
    case dropdown = "dropdown"
    case checkboxes = "checkboxes"
    case linearScale = "linear_scale"
    case multipleChoiceGrid = "multiple_choice_grid"
    case checkboxGrid = "checkbox_grid"
    case date = "date"
    case time = "time"
    case fileUpload = "file_upload"
    case rating = "rating"
    case unknown = "unknown"

    var displayLabel: String {
        switch self {
        case .shortAnswer: return "Short Answer"
        case .paragraph: return "Paragraph"
        case .multipleChoice: return "Multiple Choice"
        case .dropdown: return "Dropdown"
        case .checkboxes: return "Checkboxes"
        case .linearScale: return "Linear Scale"
        case .multipleChoiceGrid: return "Choice Grid"
        case .checkboxGrid: return "Checkbox Grid"
        case .date: return "Date"
        case .time: return "Time"
        case .fileUpload: return "File Upload"
        case .rating: return "Rating"
        case .unknown: return "Question"
        }
    }

    static func fromGoogleTypeId(_ typeId: Int) -> QuestionType {
        switch typeId {
        case 0: return .shortAnswer
        case 1: return .paragraph
        case 2: return .multipleChoice
        case 3: return .dropdown
        case 4: return .checkboxes
        case 5: return .linearScale
        case 7: return .multipleChoiceGrid
        case 9: return .date
        case 10: return .time
        case 13: return .fileUpload
        case 18: return .rating
        default: return .unknown
        }
    }
}

enum AnswerStatus: String, Codable {
    case found = "found"
    case notReleased = "not_released"
    case ungraded = "ungraded"
}

struct GridRow: Codable, Hashable {
    let entryId: Int64
    let label: String
    let columns: [String]
}

struct ParsedField: Hashable {
    let itemId: Int64
    let entryId: Int64
    let title: String
    let description: String?
    let type: QuestionType
    let required: Bool
    let choices: [String]
    let hasOtherOption: Bool
    let gridRows: [GridRow]
    let isEmailField: Bool
    let isNumberField: Bool
    let isUrlField: Bool
    let isCheckboxGrid: Bool
    let pageIndex: Int
    let maxScale: Int
    var submittedValues: [String] = []
}

struct HiddenFormMetadata: Hashable {
    var formActionUrl: String? = nil
    var fbzx: String? = nil
    var fvv: String = "1"
    var draftResponse: String = "[]"
    var pageHistory: String = "0"
    var requiresEmailCollection: Bool = false
}

struct ParsedFormStructure: Hashable {
    let title: String
    let description: String?
    let canonicalUrl: String
    let metadata: HiddenFormMetadata
    let fields: [ParsedField]
    let totalPages: Int
}

struct QuestionScoreInfo: Hashable {
    let questionTitle: String
    var pointsEarned: Double? = nil
    var pointsPossible: Double? = nil
    var explicitCorrectAnswers: [String] = []
    var feedback: String? = nil
    var isMarkedCorrect: Bool = false
}

struct ResponsePageParseResult {
    let submittedSuccessfully: Bool
    let viewScoreUrl: String?
    let confirmationMessage: String?
    let errorReason: String?
}

struct ScorePageParseResult {
    let scoreSummary: String?
    let questionScores: [QuestionScoreInfo]
}

struct ExtractedQuestionJson: Codable, Identifiable, Hashable {
    var id: String { "\(index)_\(entryId)" }
    var index: Int
    let entryId: String
    let question: String
    let description: String?
    let type: String
    let required: Bool
    let choices: [String]
    var answers: [String]
    var answerStatus: String
    var answerSource: String?
    let feedback: String?
    let gridRows: [String]?

    init(
        index: Int,
        entryId: String,
        question: String,
        description: String? = nil,
        type: String,
        required: Bool,
        choices: [String],
        answers: [String],
        answerStatus: String,
        answerSource: String? = nil,
        feedback: String? = nil,
        gridRows: [String]? = nil
    ) {
        self.index = index
        self.entryId = entryId
        self.question = question
        self.description = description
        self.type = type
        self.required = required
        self.choices = choices
        self.answers = answers
        self.answerStatus = answerStatus
        self.answerSource = answerSource
        self.feedback = feedback
        self.gridRows = gridRows
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        index = (try? c.decode(Int.self, forKey: .index)) ?? 1
        entryId = (try? c.decode(String.self, forKey: .entryId)) ?? ""
        question = (try? c.decode(String.self, forKey: .question)) ?? ""
        description = try? c.decodeIfPresent(String.self, forKey: .description)
        type = (try? c.decode(String.self, forKey: .type)) ?? "multiple_choice"
        required = (try? c.decode(Bool.self, forKey: .required)) ?? false
        choices = (try? c.decode([String].self, forKey: .choices)) ?? []
        answers = (try? c.decode([String].self, forKey: .answers)) ?? []
        answerStatus = (try? c.decode(String.self, forKey: .answerStatus)) ?? AnswerStatus.notReleased.rawValue
        answerSource = try? c.decodeIfPresent(String.self, forKey: .answerSource)
        feedback = try? c.decodeIfPresent(String.self, forKey: .feedback)
        gridRows = try? c.decodeIfPresent([String].self, forKey: .gridRows)
    }
}

struct ExtractedFormJson: Codable, Hashable {
    var title: String
    let description: String?
    let sourceUrl: String
    let extractedAt: String
    let junkAttemptSubmitted: Bool
    let answersReleased: Bool
    let scoreSummary: String?
    var statusMessage: String
    var totalQuestions: Int
    var answersFound: Int
    var questions: [ExtractedQuestionJson]

    func toPrettyJson() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(self),
              let str = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return str
    }

    init(
        title: String,
        description: String? = nil,
        sourceUrl: String,
        extractedAt: String,
        junkAttemptSubmitted: Bool,
        answersReleased: Bool,
        scoreSummary: String? = nil,
        statusMessage: String,
        totalQuestions: Int,
        answersFound: Int,
        questions: [ExtractedQuestionJson]
    ) {
        self.title = title
        self.description = description
        self.sourceUrl = sourceUrl
        self.extractedAt = extractedAt
        self.junkAttemptSubmitted = junkAttemptSubmitted
        self.answersReleased = answersReleased
        self.scoreSummary = scoreSummary
        self.statusMessage = statusMessage
        self.totalQuestions = totalQuestions
        self.answersFound = answersFound
        self.questions = questions
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = (try? c.decode(String.self, forKey: .title)) ?? "Imported Exam"
        description = try? c.decodeIfPresent(String.self, forKey: .description)
        sourceUrl = (try? c.decode(String.self, forKey: .sourceUrl)) ?? "json_import"
        extractedAt = (try? c.decode(String.self, forKey: .extractedAt)) ?? ISO8601DateFormatter().string(from: Date())
        junkAttemptSubmitted = (try? c.decode(Bool.self, forKey: .junkAttemptSubmitted)) ?? false
        answersReleased = (try? c.decode(Bool.self, forKey: .answersReleased)) ?? false
        scoreSummary = try? c.decodeIfPresent(String.self, forKey: .scoreSummary)
        statusMessage = (try? c.decode(String.self, forKey: .statusMessage)) ?? ""
        let decodedQs = (try? c.decode([ExtractedQuestionJson].self, forKey: .questions)) ?? []
        questions = decodedQs
        totalQuestions = (try? c.decode(Int.self, forKey: .totalQuestions)) ?? decodedQs.count
        answersFound = (try? c.decode(Int.self, forKey: .answersFound)) ?? decodedQs.filter { !$0.answers.isEmpty }.count
    }
}

struct ExtractedFormResult: Hashable {
    let payload: ExtractedFormJson
    let formattedJson: String
    let suggestedFileName: String
    let extractedAtEpochMs: Int64
}

enum ExtractionStage: String, CaseIterable {
    case fetchingForm = "Fetching form structure…"
    case submittingAttempt = "Submitting junk attempt…"
    case readingScore = "Checking View score page…"
    case buildingJson = "Generating JSON file…"
}

enum QuizPhase {
    case setup, inProgress, summary
}

struct QuizQuestionItem: Identifiable, Hashable {
    var id: String { source.id }
    let source: ExtractedQuestionJson
    let displayChoices: [String]
    var userSelections: [String] = []
    var userTextAnswer: String = ""
    var isChecked: Bool = false
    var isCorrect: Bool? = nil
    let isGradable: Bool
}

struct QuizSessionState {
    var phase: QuizPhase = .setup
    var quizTitle: String = ""
    var shuffleQuestions: Bool = false
    var shuffleChoices: Bool = true
    var includeUngraded: Bool = true
    var items: [QuizQuestionItem] = []
    var currentIndex: Int = 0
    var startedAtMs: Int64 = 0
    var finishedAtMs: Int64 = 0

    var currentItem: QuizQuestionItem? {
        guard currentIndex >= 0 && currentIndex < items.count else { return nil }
        return items[currentIndex]
    }

    var gradableCount: Int { items.filter(\.isGradable).count }
    var correctCount: Int { items.filter { $0.isChecked && $0.isCorrect == true }.count }
    var wrongCount: Int { items.filter { $0.isChecked && $0.isGradable && $0.isCorrect == false }.count }

    var elapsedSeconds: Int {
        guard finishedAtMs > startedAtMs else { return 0 }
        return max(1, Int((finishedAtMs - startedAtMs) / 1000))
    }
}

struct FormExportEntity: Codable, Identifiable, Hashable {
    let id: Int64
    var title: String
    var sourceUrl: String
    var suggestedFileName: String
    var totalQuestions: Int
    var answersFound: Int
    var junkAttemptSubmitted: Bool
    var answersReleased: Bool
    var scoreSummary: String?
    var statusMessage: String
    var formattedJson: String
    var extractedAtEpochMs: Int64
    var bestScorePct: Int?
    var attemptCount: Int
    var lastAttemptEpochMs: Int64?
    var lastResumeIndex: Int
    var missedIndices: [Int]
}

struct QuizAttemptEntity: Codable, Identifiable, Hashable {
    let id: Int64
    let examId: Int64
    let examTitle: String
    let scorePct: Int
    let correctCount: Int
    let totalGradable: Int
    let wrongCount: Int
    let elapsedSeconds: Int
    let timestampEpochMs: Int64
}

struct RecallStoreData: Codable {
    var nextExamId: Int64 = 1
    var nextAttemptId: Int64 = 1
    var exams: [FormExportEntity] = []
    var attempts: [QuizAttemptEntity] = []
}

enum ThemeModeOption: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
}

struct AppSettings: Codable, Equatable {
    var onboardingSeen: Bool = false
    var hapticsEnabled: Bool = true
    var soundsEnabled: Bool = false
    var showAnswerImmediately: Bool = true
    var themeMode: ThemeModeOption = .light
    var trueBlack: Bool = false
    var languageCode: String = "system" // "system" | "en" | "ar"
    var fontScale: Double? = nil
}

enum PrimaryTab: String, CaseIterable, Identifiable {
    case library, importTab, progress, settings
    var id: String { rawValue }
}

enum AppScreen: Hashable {
    case importWizard
    case scoreBrowser
    case pasteBlocks
    case newQuestion
    case pasteResultsPage
    case reviewAnswers
    case examDetail
    case quizRunner
    case quizResults
    case quizMissed
    case jsonInspector
    case languagePicker
}

enum WizardStep: Int {
    case linkInput = 0
    case whatWeFound = 1
    case methodSelection = 2
    case safetyCheck = 3
    case liveLearning = 4
}
