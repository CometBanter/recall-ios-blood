import SwiftUI
import UIKit

struct PasteBlocksView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    @State private var examTitle: String = ""
    @State private var rawBlocks: String = ""
    @State private var parseResult: QuestionBlockParseResult? = nil

    var body: some View {
        let s = store.strings
        VStack(spacing: 0) {
            header(title: s.pasteQuestions)
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    TextField("Exam title", text: $examTitle)
                        .padding(14)
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.outline, lineWidth: 1))

                    RecallCard(padding: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Q / A / X / W format")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(palette.muted)
                                Spacer()
                                Button("Paste") {
                                    if let clip = UIPasteboard.general.string {
                                        rawBlocks = clip
                                        parseResult = QuestionBlockParser.parse(clip)
                                    }
                                }
                                .font(.caption.weight(.bold))
                                .foregroundStyle(palette.primary)
                                .frame(minHeight: 36)
                            }
                            TextEditor(text: $rawBlocks)
                                .frame(minHeight: 210)
                                .font(.system(.subheadline, design: .monospaced))
                                .scrollContentBackground(.hidden)
                                .onChange(of: rawBlocks) { newValue in
                                    parseResult = QuestionBlockParser.parse(newValue)
                                }
                        }
                    }

                    if let res = parseResult {
                        HStack(spacing: 8) {
                            RecallStatusPill(
                                text: "\(res.validQuestions.count) ready",
                                background: palette.limeContainer,
                                foreground: palette.onLimeContainer
                            )
                            if !res.issues.isEmpty {
                                RecallStatusPill(
                                    text: "\(res.issues.count) issue\(res.issues.count == 1 ? "" : "s")",
                                    background: palette.coralContainer,
                                    foreground: palette.onCoralContainer
                                )
                            }
                        }

                        ForEach(res.issues) { issue in
                            Text(issue.message)
                                .font(.caption)
                                .foregroundStyle(palette.onCoralContainer)
                        }
                    }

                    Button(s.saveExam) {
                        let parsed = QuestionBlockParser.parse(rawBlocks)
                        guard !parsed.validQuestions.isEmpty else {
                            store.showToast("Paste at least one valid Q/A/X block")
                            return
                        }
                        store.saveCustomExam(
                            title: examTitle,
                            questions: parsed.validQuestions,
                            sourceLabel: "pasted_blocks"
                        )
                    }
                    .buttonStyle(RecallPrimaryButtonStyle())

                    Button(s.copyAiPrompt) {
                        store.copyAiPrompt()
                    }
                    .buttonStyle(RecallSecondaryButtonStyle())
                }
                .padding(18)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func header(title: String) -> some View {
        HStack(spacing: 12) {
            RecallCircleBackButton { store.pop() }
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(palette.ink)
            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
    }
}

struct NewQuestionView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    @State private var examTitle: String = "Custom Exam"
    @State private var questionText: String = ""
    @State private var correctAnswer: String = ""
    @State private var wrong1: String = ""
    @State private var wrong2: String = ""
    @State private var wrong3: String = ""
    @State private var explanation: String = ""

    var body: some View {
        let s = store.strings
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                Text(s.writeByHand)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(palette.ink)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if store.editingExamId == nil {
                        field("Exam title", text: $examTitle)
                    }
                    field("Question", text: $questionText)
                    field("Correct answer (A)", text: $correctAnswer)
                    field("Wrong choice 1 (X)", text: $wrong1)
                    field("Wrong choice 2 (X)", text: $wrong2)
                    field("Wrong choice 3 (X)", text: $wrong3)
                    field("Why? (optional)", text: $explanation)

                    Button(s.saveExam) {
                        let q = questionText.trimmingCharacters(in: .whitespacesAndNewlines)
                        let a = correctAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
                        let wrongs = [wrong1, wrong2, wrong3]
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }
                        guard !q.isEmpty, !a.isEmpty else {
                            store.showToast("Enter a question and correct answer")
                            return
                        }
                        let choices = wrongs.isEmpty ? [] : ([a] + wrongs)
                        let newQ = ExtractedQuestionJson(
                            index: 1,
                            entryId: "entry.manual_\(Int64(Date().timeIntervalSince1970 * 1000))",
                            question: q,
                            type: choices.isEmpty ? QuestionType.shortAnswer.rawValue : QuestionType.multipleChoice.rawValue,
                            required: true,
                            choices: choices,
                            answers: [a],
                            answerStatus: AnswerStatus.found.rawValue,
                            answerSource: "manual",
                            feedback: explanation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : explanation
                        )
                        store.appendSingleQuestion(newQ, newExamTitle: examTitle)
                    }
                    .buttonStyle(RecallPrimaryButtonStyle())
                    .padding(.top, 6)
                }
                .padding(18)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func field(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .padding(14)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.outline, lineWidth: 1))
    }
}

struct PasteResultsView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var pastedText: String = ""

    var body: some View {
        let s = store.strings
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                Text(s.myResultsPage)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(palette.ink)
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Open your Google Forms View Score page directly in Recall's browser, or paste the page text/HTML below.")
                        .font(.subheadline)
                        .foregroundStyle(palette.muted)

                    Button {
                        store.openScoreBrowser(fromExamDetail: false)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "safari.fill")
                            Text("Open Score Page Browser")
                        }
                    }
                    .buttonStyle(RecallPrimaryButtonStyle())

                    RecallCard(padding: 12) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Or paste results text / HTML")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(palette.muted)
                                Spacer()
                                Button("Paste") {
                                    if let clip = UIPasteboard.general.string {
                                        pastedText = clip
                                    }
                                }
                                .font(.caption.weight(.bold))
                                .foregroundStyle(palette.primary)
                                .frame(minHeight: 36)
                            }
                            TextEditor(text: $pastedText)
                                .frame(minHeight: 190)
                                .font(.caption)
                                .scrollContentBackground(.hidden)
                        }
                    }

                    Button("Read answers") {
                        store.applyPastedResults(text: pastedText)
                    }
                    .buttonStyle(RecallSecondaryButtonStyle())
                }
                .padding(18)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }
}
