import Foundation

struct FetchedFormBundle: Hashable {
    let form: ParsedFormStructure
    let rawHtml: String
    let safetyReport: FormSafetyReport
}

struct LearnedLiveItem: Identifiable, Hashable {
    let id = UUID()
    let questionNumber: Int
    let title: String
    let badge: String
}

struct ScorePageContext: Hashable {
    let viewScoreUrl: String?
    let confirmationHtml: String?
    let formResponseUrl: String?
}

enum FormFetchOutcome {
    case success(FetchedFormBundle)
    case failure(title: String, message: String)
}

final class GoogleFormsExtractor {
    /// Same desktop user agent the Android build uses, so both apps get the same
    /// Google Forms HTML (and the same score page markup) to parse.
    private static let userAgent =
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"

    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.httpCookieAcceptPolicy = .always
        config.httpShouldSetCookies = true
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.timeoutIntervalForRequest = 20
        config.timeoutIntervalForResource = 30
        config.httpAdditionalHeaders = ["User-Agent": Self.userAgent]
        self.session = URLSession(configuration: config)
    }

    func fetchFormReadOnly(rawUrl: String) async -> FormFetchOutcome {
        let normalized = GoogleFormsUrlValidator.normalizeInput(rawUrl)
        guard GoogleFormsUrlValidator.isValidGoogleFormUrl(normalized),
              let url = URL(string: normalized) else {
            return .failure(
                title: "Invalid link",
                message: "Please paste a valid docs.google.com/forms/... or forms.gle/... URL."
            )
        }

        do {
            var req = URLRequest(url: url)
            req.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
            req.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
            req.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")

            let (data, response) = try await session.data(for: req)
            let http = response as? HTTPURLResponse
            let status = http?.statusCode ?? 200
            let finalUrl = http?.url?.absoluteString ?? normalized
            if status >= 400 {
                return .failure(
                    title: "Could not open form (\(status))",
                    message: "Google returned HTTP \(status). Make sure the form is public."
                )
            }
            let body = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
            let parsed = GoogleFormsHtmlParser.parseViewForm(html: body, finalUrl: finalUrl)
            guard let form = parsed.form else {
                return .failure(
                    title: parsed.errorTitle ?? "Could not read form",
                    message: parsed.errorMessage ?? "Unable to parse Google Form."
                )
            }
            guard !form.fields.isEmpty else {
                return .failure(
                    title: "No questions found",
                    message: "This form appears to have no extractable question fields."
                )
            }
            let safety = FormSafetyChecker.evaluate(form: form, rawHtml: body)
            return .success(FetchedFormBundle(form: form, rawHtml: body, safetyReport: safety))
        } catch {
            return .failure(
                title: "Network error",
                message: "Could not reach Google Forms. Check your connection and try again."
            )
        }
    }

    func buildStructureOnlyResult(_ form: ParsedFormStructure) -> ExtractedFormResult {
        let questions = form.fields.enumerated().map { idx, f in
            ExtractedQuestionJson(
                index: idx + 1,
                entryId: "entry.\(f.entryId)",
                question: f.title,
                description: f.description,
                type: f.type.rawValue,
                required: f.required,
                choices: f.choices,
                answers: [],
                answerStatus: AnswerStatus.notReleased.rawValue,
                gridRows: f.gridRows.isEmpty ? nil : f.gridRows.map(\.label)
            )
        }
        return wrapResult(
            form: form,
            questions: questions,
            junkSubmitted: false,
            answersReleased: false,
            scoreSummary: nil,
            statusMessage: "Read \(questions.count) questions. Ready to add answers."
        )
    }

    func applyPastedResultsPage(
        form: ParsedFormStructure,
        pastedHtml: String,
        plainText: String = "",
        junkSubmitted: Bool = false
    ) -> ExtractedFormResult {
        let parsed = GoogleFormsScoreParser.parseViewScoreTextOrHtml(
            html: pastedHtml,
            plainText: plainText,
            fields: form.fields
        )
        var found = 0
        var questions: [ExtractedQuestionJson] = []
        for (i, f) in form.fields.enumerated() {
            let info = i < parsed.questionScores.count ? parsed.questionScores[i] : nil
            let explicit = info?.explicitCorrectAnswers ?? []
            let resolved: [String]
            if !explicit.isEmpty {
                resolved = explicit
            } else if info?.isMarkedCorrect == true && !f.submittedValues.isEmpty {
                resolved = f.submittedValues
            } else {
                resolved = []
            }
            if !resolved.isEmpty {
                found += 1
                questions.append(ExtractedQuestionJson(
                    index: i + 1,
                    entryId: "entry.\(f.entryId)",
                    question: f.title,
                    description: f.description,
                    type: f.type.rawValue,
                    required: f.required,
                    choices: f.choices,
                    answers: resolved,
                    answerStatus: AnswerStatus.found.rawValue,
                    answerSource: explicit.isEmpty ? "junk_attempt_scored_correct" : "viewscore_correct_answer",
                    feedback: info?.feedback,
                    gridRows: f.gridRows.isEmpty ? nil : f.gridRows.map(\.label)
                ))
            } else {
                questions.append(ExtractedQuestionJson(
                    index: i + 1,
                    entryId: "entry.\(f.entryId)",
                    question: f.title,
                    description: f.description,
                    type: f.type.rawValue,
                    required: f.required,
                    choices: f.choices,
                    answers: [],
                    answerStatus: AnswerStatus.notReleased.rawValue,
                    feedback: info?.feedback,
                    gridRows: f.gridRows.isEmpty ? nil : f.gridRows.map(\.label)
                ))
            }
        }
        let msg = found > 0
            ? "Read \(found) answer\(found == 1 ? "" : "s") from the score page."
            : "Could not detect explicit Correct answer blocks. Tap any question to set it manually."
        return wrapResult(
            form: form,
            questions: questions,
            junkSubmitted: junkSubmitted,
            answersReleased: found > 0 || parsed.scoreSummary != nil,
            scoreSummary: parsed.scoreSummary,
            statusMessage: msg
        )
    }

    func submitAndLearnFromBundle(
        bundle: FetchedFormBundle,
        fallbackEmail: String,
        onScoreContextReady: @MainActor @escaping (ScorePageContext) -> Void,
        onStageChange: @MainActor @escaping (ExtractionStage, Int, Int, [LearnedLiveItem]) -> Void
    ) async -> ExtractedFormResult {
        let form = bundle.form
        let email = fallbackEmail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "guest@example.com"
            : fallbackEmail.trimmingCharacters(in: .whitespacesAndNewlines)

        let fieldsWithJunk = form.fields.map { f -> ParsedField in
            var copy = f
            copy.submittedValues = buildJunkValues(f, email: email)
            return copy
        }

        let total = fieldsWithJunk.count
        var junkSubmitted = false
        var answersReleased = false
        var scoreSummary: String? = nil
        var submitNote: String? = nil
        var scoreMap: [Int: QuestionScoreInfo] = [:]
        var liveFeed: [LearnedLiveItem] = []

        await onStageChange(.submittingAttempt, 0, total, [])
        let responseUrlStr = GoogleFormsUrlValidator.toFormResponseUrl(
            form.canonicalUrl,
            formActionOverride: form.metadata.formActionUrl
        )

        if let responseUrl = URL(string: responseUrlStr) {
            do {
                let body1 = buildFormEntries(form: form, fields: fieldsWithJunk, email: email, minimalMeta: false)
                var (code, html, finalUrl) = try await postForm(url: responseUrl, referer: form.canonicalUrl, entries: body1)
                var confirm = GoogleFormsScoreParser.parseFormResponsePage(html: html, finalUrl: finalUrl)

                if !confirm.submittedSuccessfully && (code == 400 || code == 403 || code == 500) {
                    let body2 = buildFormEntries(form: form, fields: fieldsWithJunk, email: email, minimalMeta: true)
                    (code, html, finalUrl) = try await postForm(url: responseUrl, referer: form.canonicalUrl, entries: body2)
                    confirm = GoogleFormsScoreParser.parseFormResponsePage(html: html, finalUrl: finalUrl)
                }

                junkSubmitted = confirm.submittedSuccessfully
                submitNote = confirm.errorReason ?? confirm.confirmationMessage
                let viewScoreUrl = confirm.viewScoreUrl
                    .map(GoogleFormsScoreParser.unescapeUrl)
                    .map { GoogleFormsUrlValidator.resolveRelativeUrl(base: finalUrl, relative: $0) }

                if junkSubmitted || viewScoreUrl != nil {
                    await onScoreContextReady(ScorePageContext(
                        viewScoreUrl: viewScoreUrl,
                        confirmationHtml: html.isEmpty ? nil : html,
                        formResponseUrl: finalUrl
                    ))
                }

                if let vsUrl = viewScoreUrl {
                    await onStageChange(.readingScore, 0, total, [])
                    let enUrl = ensureEnglishHl(vsUrl)
                    let candidates = enUrl == vsUrl ? [vsUrl] : [vsUrl, enUrl]
                    for cand in candidates {
                        guard let u = URL(string: cand) else { continue }
                        var req = URLRequest(url: u)
                        req.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
                        req.setValue(finalUrl, forHTTPHeaderField: "Referer")
                        guard let (sdata, sresp) = try? await session.data(for: req),
                              ((sresp as? HTTPURLResponse)?.statusCode ?? 200) < 400 else {
                            continue
                        }
                        let shtml = String(data: sdata, encoding: .utf8) ?? String(decoding: sdata, as: UTF8.self)
                        let parsed = GoogleFormsScoreParser.parseViewScorePage(html: shtml, fields: fieldsWithJunk)
                        if scoreSummary == nil { scoreSummary = parsed.scoreSummary }
                        var matched = 0
                        scoreMap.removeAll()
                        liveFeed.removeAll()
                        for (i, info) in parsed.questionScores.enumerated() {
                            scoreMap[i] = info
                            let firstAns = info.explicitCorrectAnswers.first ??
                                (info.isMarkedCorrect ? fieldsWithJunk[i].submittedValues.first : nil)
                            if let ans = firstAns {
                                matched += 1
                                liveFeed.insert(LearnedLiveItem(
                                    questionNumber: i + 1,
                                    title: fieldsWithJunk[i].title,
                                    badge: String(ans.prefix(12))
                                ), at: 0)
                            }
                        }
                        if matched > 0 {
                            answersReleased = true
                            await onStageChange(.buildingJson, matched, total, Array(liveFeed.prefix(4)))
                            break
                        }
                    }
                    if scoreSummary != nil { answersReleased = true }
                }
            } catch {
                submitNote = "Submitted check failed due to a network error. Questions are still saved."
            }
        }

        var found = 0
        var questions: [ExtractedQuestionJson] = []
        for (i, f) in fieldsWithJunk.enumerated() {
            let info = scoreMap[i]
            let explicit = info?.explicitCorrectAnswers ?? []
            var resolved: [String] = []
            var status = AnswerStatus.notReleased
            var source: String? = nil

            if !explicit.isEmpty {
                resolved = explicit
                status = .found
                source = "viewscore_correct_answer"
                found += 1
            } else if info?.isMarkedCorrect == true && !f.submittedValues.isEmpty {
                resolved = f.submittedValues
                status = .found
                source = "junk_attempt_scored_correct"
                found += 1
            } else if answersReleased && info?.pointsPossible == 0 {
                status = .ungraded
            }

            questions.append(ExtractedQuestionJson(
                index: i + 1,
                entryId: "entry.\(f.entryId)",
                question: f.title,
                description: f.description,
                type: f.type.rawValue,
                required: f.required,
                choices: f.choices,
                answers: resolved,
                answerStatus: status.rawValue,
                answerSource: source,
                feedback: info?.feedback,
                gridRows: f.gridRows.isEmpty ? nil : f.gridRows.map(\.label)
            ))
        }

        let statusMessage: String
        if found > 0 {
            statusMessage = "Learned \(found) of \(questions.count) answers from the results page."
        } else if junkSubmitted {
            statusMessage = "Attempt submitted, but this form didn't release answers right away. Tap any question to set it."
        } else {
            statusMessage = "Saved \(questions.count) questions. \(submitNote ?? "")"
        }

        return wrapResult(
            form: form,
            questions: questions,
            junkSubmitted: junkSubmitted,
            answersReleased: answersReleased,
            scoreSummary: scoreSummary,
            statusMessage: statusMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private func postForm(
        url: URL,
        referer: String,
        entries: [(String, String)]
    ) async throws -> (Int, String, String) {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        let encoded = entries.map { k, v in
            let ek = k.addingPercentEncoding(withAllowedCharacters: allowed) ?? k
            let ev = v.addingPercentEncoding(withAllowedCharacters: allowed) ?? v
            return "\(ek)=\(ev)"
        }.joined(separator: "&")

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.httpBody = encoded.data(using: .utf8)
        req.setValue("application/x-www-form-urlencoded; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        req.setValue(referer, forHTTPHeaderField: "Referer")
        req.setValue("https://docs.google.com", forHTTPHeaderField: "Origin")

        let (data, response) = try await session.data(for: req)
        let http = response as? HTTPURLResponse
        let code = http?.statusCode ?? 200
        let finalUrl = http?.url?.absoluteString ?? url.absoluteString
        let html = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
        return (code, html, finalUrl)
    }

    private func ensureEnglishHl(_ url: String) -> String {
        if url.lowercased().contains("hl=") { return url }
        return url.contains("?") ? "\(url)&hl=en" : "\(url)?hl=en"
    }

    private func buildJunkValues(_ field: ParsedField, email: String) -> [String] {
        switch field.type {
        case .multipleChoice, .dropdown, .linearScale, .rating, .checkboxes:
            if let first = field.choices.first { return [first] }
            if field.hasOtherOption { return ["__other_option__"] }
            return ["1"]
        case .shortAnswer:
            if field.isEmailField { return [email] }
            if field.isNumberField { return ["1"] }
            if field.isUrlField { return ["https://example.com"] }
            return ["test"]
        case .paragraph:
            return ["test response"]
        case .date:
            return ["2025-01-01"]
        case .time:
            return ["12:00"]
        case .multipleChoiceGrid, .checkboxGrid:
            return field.gridRows.compactMap { r in
                r.columns.first.map { "\(r.label): \($0)" }
            }
        case .fileUpload, .unknown:
            return []
        }
    }

    private func buildFormEntries(
        form: ParsedFormStructure,
        fields: [ParsedField],
        email: String,
        minimalMeta: Bool
    ) -> [(String, String)] {
        var entries: [(String, String)] = []
        for f in fields {
            switch f.type {
            case .multipleChoiceGrid, .checkboxGrid:
                for r in f.gridRows {
                    if let col = r.columns.first {
                        entries.append(("entry.\(r.entryId)", col))
                        entries.append(("entry.\(r.entryId)_sentinel", ""))
                    }
                }
            case .date:
                entries.append(("entry.\(f.entryId)_year", "2025"))
                entries.append(("entry.\(f.entryId)_month", "01"))
                entries.append(("entry.\(f.entryId)_day", "01"))
            case .time:
                entries.append(("entry.\(f.entryId)_hour", "12"))
                entries.append(("entry.\(f.entryId)_minute", "00"))
            case .multipleChoice, .dropdown, .checkboxes, .linearScale, .rating:
                guard let v = f.submittedValues.first else { continue }
                if v == "__other_option__" {
                    entries.append(("entry.\(f.entryId)", "__other_option__"))
                    entries.append(("entry.\(f.entryId).other_option_response", "test"))
                } else {
                    entries.append(("entry.\(f.entryId)", v))
                }
                entries.append(("entry.\(f.entryId)_sentinel", ""))
            case .fileUpload:
                break
            default:
                for v in f.submittedValues {
                    entries.append(("entry.\(f.entryId)", v))
                }
            }
        }
        if form.metadata.requiresEmailCollection {
            entries.append(("emailAddress", email))
        }
        entries.append(("fvv", minimalMeta ? "1" : form.metadata.fvv))
        if !minimalMeta {
            entries.append(("draftResponse", form.metadata.draftResponse))
        }
        let pageHistory: String
        if form.totalPages > 1 {
            pageHistory = (0..<form.totalPages).map(String.init).joined(separator: ",")
        } else {
            let ph = form.metadata.pageHistory.trimmingCharacters(in: .whitespacesAndNewlines)
            pageHistory = ph.isEmpty ? "0" : ph
        }
        entries.append(("pageHistory", pageHistory))
        if let fbzx = form.metadata.fbzx, !fbzx.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            entries.append(("fbzx", fbzx))
        }
        return entries
    }

    private func wrapResult(
        form: ParsedFormStructure,
        questions: [ExtractedQuestionJson],
        junkSubmitted: Bool,
        answersReleased: Bool,
        scoreSummary: String?,
        statusMessage: String
    ) -> ExtractedFormResult {
        let now = Date()
        let nowMs = Int64(now.timeIntervalSince1970 * 1000)
        let iso = ISO8601DateFormatter().string(from: now)
        let found = questions.filter { !$0.answers.isEmpty }.count
        let payload = ExtractedFormJson(
            title: form.title,
            description: form.description,
            sourceUrl: form.canonicalUrl,
            extractedAt: iso,
            junkAttemptSubmitted: junkSubmitted,
            answersReleased: answersReleased,
            scoreSummary: scoreSummary,
            statusMessage: statusMessage,
            totalQuestions: questions.count,
            answersFound: found,
            questions: questions
        )
        return ExtractedFormResult(
            payload: payload,
            formattedJson: payload.toPrettyJson(),
            suggestedFileName: GoogleFormsUrlValidator.sanitizeFileName(form.title),
            extractedAtEpochMs: nowMs
        )
    }
}
