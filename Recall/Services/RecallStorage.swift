import Foundation

final class RecallStorage {
    private let settingsKey = "recall_ios_settings_v1"
    private let storeURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        self.storeURL = docs.appendingPathComponent("recall_store.json")
    }

    func loadSettings() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: settingsKey),
              let decoded = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return AppSettings()
        }
        return decoded
    }

    func saveSettings(_ settings: AppSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: settingsKey)
        }
    }

    func loadStore() -> RecallStoreData {
        guard let data = try? Data(contentsOf: storeURL),
              var decoded = try? JSONDecoder().decode(RecallStoreData.self, from: data) else {
            return RecallStoreData()
        }
        if decoded.nextExamId <= 0 {
            decoded.nextExamId = (decoded.exams.map(\.id).max() ?? 0) + 1
        }
        if decoded.nextAttemptId <= 0 {
            decoded.nextAttemptId = (decoded.attempts.map(\.id).max() ?? 0) + 1
        }
        return decoded
    }

    func saveStore(_ store: RecallStoreData) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(store) else { return }
        try? data.write(to: storeURL, options: [.atomic])
    }

    func upsertResult(_ store: inout RecallStoreData, result: ExtractedFormResult, existingId: Int64?) -> Int64 {
        let p = result.payload
        if let id = existingId, let idx = store.exams.firstIndex(where: { $0.id == id }) {
            store.exams[idx].title = p.title
            store.exams[idx].sourceUrl = p.sourceUrl
            store.exams[idx].suggestedFileName = result.suggestedFileName
            store.exams[idx].totalQuestions = p.totalQuestions
            store.exams[idx].answersFound = p.answersFound
            store.exams[idx].junkAttemptSubmitted = p.junkAttemptSubmitted
            store.exams[idx].answersReleased = p.answersReleased
            store.exams[idx].scoreSummary = p.scoreSummary
            store.exams[idx].statusMessage = p.statusMessage
            store.exams[idx].formattedJson = result.formattedJson
            store.exams[idx].extractedAtEpochMs = result.extractedAtEpochMs
            saveStore(store)
            return id
        }

        let newId = max(1, store.nextExamId)
        store.nextExamId = newId + 1
        let entity = FormExportEntity(
            id: newId,
            title: p.title,
            sourceUrl: p.sourceUrl,
            suggestedFileName: result.suggestedFileName,
            totalQuestions: p.totalQuestions,
            answersFound: p.answersFound,
            junkAttemptSubmitted: p.junkAttemptSubmitted,
            answersReleased: p.answersReleased,
            scoreSummary: p.scoreSummary,
            statusMessage: p.statusMessage,
            formattedJson: result.formattedJson,
            extractedAtEpochMs: result.extractedAtEpochMs,
            bestScorePct: nil,
            attemptCount: 0,
            lastAttemptEpochMs: nil,
            lastResumeIndex: 0,
            missedIndices: []
        )
        store.exams.insert(entity, at: 0)
        saveStore(store)
        return newId
    }

    func recordAttempt(
        _ store: inout RecallStoreData,
        examId: Int64,
        examTitle: String,
        scorePct: Int,
        correctCount: Int,
        totalGradable: Int,
        wrongCount: Int,
        elapsedSeconds: Int,
        missedIndices: [Int]
    ) {
        let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
        let aid = max(1, store.nextAttemptId)
        store.nextAttemptId = aid + 1
        store.attempts.insert(QuizAttemptEntity(
            id: aid,
            examId: examId,
            examTitle: examTitle,
            scorePct: scorePct,
            correctCount: correctCount,
            totalGradable: totalGradable,
            wrongCount: wrongCount,
            elapsedSeconds: elapsedSeconds,
            timestampEpochMs: nowMs
        ), at: 0)
        if let idx = store.exams.firstIndex(where: { $0.id == examId }) {
            let prevBest = store.exams[idx].bestScorePct ?? 0
            store.exams[idx].bestScorePct = max(prevBest, scorePct)
            store.exams[idx].attemptCount += 1
            store.exams[idx].lastAttemptEpochMs = nowMs
            store.exams[idx].lastResumeIndex = 0
            store.exams[idx].missedIndices = Array(Set(missedIndices)).sorted()
        }
        saveStore(store)
    }

    static func toExtractedResult(_ entity: FormExportEntity) -> ExtractedFormResult? {
        guard let data = entity.formattedJson.data(using: .utf8),
              let payload = try? JSONDecoder().decode(ExtractedFormJson.self, from: data) else {
            return nil
        }
        return ExtractedFormResult(
            payload: payload,
            formattedJson: entity.formattedJson,
            suggestedFileName: entity.suggestedFileName,
            extractedAtEpochMs: entity.extractedAtEpochMs
        )
    }
}
