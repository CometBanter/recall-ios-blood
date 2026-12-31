#if DEBUG
import SwiftUI

/// Debug-only harness used by CI to photograph each screen for the
/// Android/iOS side-by-side comparison. Launch with:
///   -screenshot <onboarding|library|import|progress|settings|examDetail|quizRunner|quizResults|languagePicker>
struct ScreenshotRoot: View {
    @StateObject private var store = RecallStore()
    let screen: String
    @State private var ready = false

    var body: some View {
        Group {
            if ready {
                RootContainerView()
                    .environmentObject(store)
            } else {
                Color.clear
            }
        }
        .task { await setUp() }
    }

    private func setUp() async {
        if store.store.exams.isEmpty {
            let demo = ScreenshotRoot.demoExamJson
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("screenshot_demo.json")
            try? demo.data(using: .utf8)?.write(to: url)
            store.importJsonFile(url: url)
        }
        store.path = []
        store.activeTab = .library

        if screen == "onboarding" {
            store.updateSettings { $0.onboardingSeen = false }
            ready = true
            return
        }

        store.updateSettings { $0.onboardingSeen = true }

        switch screen {
        case "library":
            store.activeTab = .library
        case "import":
            store.activeTab = .importTab
        case "progress":
            store.activeTab = .progress
        case "settings":
            store.activeTab = .settings
        case "languagePicker":
            store.activeTab = .settings
            store.path = [.languagePicker]
        case "examDetail", "quizRunner", "quizResults":
            if let exam = store.store.exams.first {
                store.openExam(exam)
                if screen == "examDetail" {
                    store.path = [.examDetail]
                } else {
                    store.startQuiz()
                    if screen == "quizResults" {
                        var state = store.quizState
                        for i in state.items.indices {
                            state.items[i].isChecked = true
                            state.items[i].isCorrect = i % 3 != 1
                        }
                        state.finishedAtMs = Int64(Date().timeIntervalSince1970 * 1000)
                        store.quizState = state
                        store.lastRunScorePct = 67
                        store.lastRunIsPersonalBest = false
                        store.path = [.quizResults]
                    }
                }
            }
        default:
            store.activeTab = .library
        }
        ready = true
    }

    static let demoExamJson = """
    {
      "title": "Biology Unit 4 · Cell Division",
      "description": "Mitosis, meiosis and the cell cycle.",
      "sourceUrl": "https://docs.google.com/forms/d/e/demo/viewform",
      "extractedAt": "2026-12-31T20:00:00Z",
      "junkAttemptSubmitted": true,
      "answersReleased": true,
      "statusMessage": "All 6 answers ready for offline practice.",
      "totalQuestions": 6,
      "answersFound": 6,
      "questions": [
        {"index": 1, "entryId": "e1", "question": "Which phase of mitosis do chromosomes line up along the equator?", "type": "multiple_choice", "required": true, "choices": ["Prophase", "Metaphase", "Anaphase", "Telophase"], "answers": ["Metaphase"], "answerStatus": "found", "answerSource": "learned", "feedback": "Metaphase is the alignment phase."},
        {"index": 2, "entryId": "e2", "question": "Mitosis produces two genetically identical daughter cells.", "type": "multiple_choice", "required": true, "choices": ["True", "False"], "answers": ["True"], "answerStatus": "found", "answerSource": "learned", "feedback": null},
        {"index": 3, "entryId": "e3", "question": "During which phase does DNA replicate?", "type": "multiple_choice", "required": true, "choices": ["G1", "S", "G2", "M"], "answers": ["S"], "answerStatus": "found", "answerSource": "learned", "feedback": "S phase is synthesis."},
        {"index": 4, "entryId": "e4", "question": "Meiosis halves the chromosome number.", "type": "multiple_choice", "required": true, "choices": ["True", "False"], "answers": ["True"], "answerStatus": "found", "answerSource": "learned", "feedback": null},
        {"index": 5, "entryId": "e5", "question": "Name the structure that pulls chromatids apart.", "type": "short_answer", "required": true, "choices": [], "answers": ["Spindle fibre"], "answerStatus": "found", "answerSource": "learned", "feedback": null},
        {"index": 6, "entryId": "e6", "question": "Crossing over happens in which stage of meiosis?", "type": "multiple_choice", "required": true, "choices": ["Prophase I", "Metaphase I", "Anaphase II", "Telophase II"], "answers": ["Prophase I"], "answerStatus": "found", "answerSource": "learned", "feedback": null}
      ]
    }
    """
}
#endif
