import SwiftUI

// MARK: - Paste Q/A/X/W blocks

struct PasteBlocksView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var examTitle = ""
    @State private var rawText = ""

    private var parsed: QuestionBlockParseResult { QuestionBlockParser.parse(rawText) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    store.pop()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(palette.ink)
                        .frame(width: 46, height: 46)
                        .background(palette.subtle)
                        .clipShape(Circle())
                }
                .buttonStyle(RecallPressStyle(pressedScale: 0.92))
                Spacer()
                Text("Paste questions")
                    .font(RecallType.titleMedium)
                    .foregroundStyle(palette.ink)
                Spacer()
                Button {
                    rawText = """
                    Q: A 2 kg block slides down a frictionless incline at 30°. What is its acceleration?
                    A: 4.9 m/s²
                    X: 8.5 m/s²
                    X: 9.8 m/s²
                    W: Along the slope only mg sin 30° acts.

                    Q: Momentum is conserved in every collision.
                    A: True
                    X: False
                    W: Even when kinetic energy is lost.
                    """
                } label: {
                    Text("Example")
                        .font(RecallType.labelLarge)
                        .foregroundStyle(palette.primary)
                }
                .buttonStyle(.plain)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Q: question   A: correct   X: wrong   W: why")
                        .font(RecallType.labelMedium)
                        .foregroundStyle(palette.muted)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.subtle)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Exam title")
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.muted)
                        TextField("e.g. Physics — Final Revision", text: $examTitle)
                            .font(RecallType.bodyMedium)
                            .padding(12)
                            .background(palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(palette.outline, lineWidth: 1)
                            )
                    }

                    TextEditor(text: $rawText)
                        .font(RecallType.mono(13))
                        .frame(minHeight: 260)
                        .padding(10)
                        .scrollContentBackground(.hidden)
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )

                    if !rawText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        HStack(spacing: 8) {
                            Text("✓ \(parsed.validQuestions.count) ready")
                                .font(RecallType.labelMedium)
                                .foregroundStyle(palette.onLimeContainer)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(palette.limeContainer)
                                .clipShape(Capsule())
                            if !parsed.issues.isEmpty {
                                Text("\(parsed.issues.count) need\(parsed.issues.count == 1 ? "s" : "") fixing")
                                    .font(RecallType.labelMedium)
                                    .foregroundStyle(palette.onCoralContainer)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(palette.coralContainer)
                                    .clipShape(Capsule())
                            }
                        }

                        if let issue = parsed.issues.first {
                            HStack(spacing: 10) {
                                Image(systemName: "exclamationmark.circle")
                                    .font(.system(size: 16, weight: .regular))
                                    .foregroundStyle(palette.onCoralContainer)
                                Text(issue.message)
                                    .font(RecallType.bodySmall)
                                    .foregroundStyle(palette.onCoralContainer)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(palette.coralContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }
                }
                .padding(.vertical, 10)
            }

            VStack(spacing: 6) {
                Button {
                    let title = examTitle.trimmingCharacters(in: .whitespaces).isEmpty ? "Pasted Exam" : examTitle
                    store.saveCustomExam(title: title, questions: parsed.validQuestions, sourceLabel: "Pasted blocks")
                } label: {
                    HStack(spacing: 8) {
                        Text("Add \(parsed.validQuestions.count) question\(parsed.validQuestions.count == 1 ? "" : "s")")
                            .font(RecallType.titleMedium)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(Color.white)
                    .background(palette.primary.opacity(parsed.validQuestions.isEmpty ? 0.4 : 1))
                    .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())
                .disabled(parsed.validQuestions.isEmpty)

                Text("Every question needs an A: and at least one X:.")
                    .font(RecallType.labelSmall)
                    .foregroundStyle(palette.muted)
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .background(palette.background.ignoresSafeArea())
    }
}

// MARK: - Write one question by hand

struct NewQuestionView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var examTitle = "Custom Exam"
    @State private var isTrueFalse = false
    @State private var questionText = ""
    @State private var correctAnswer = ""
    @State private var tfAnswerIsTrue = true
    @State private var wrongChoices: [String] = ["", ""]
    @State private var whyText = ""

    private var canSave: Bool {
        guard !questionText.trimmingCharacters(in: .whitespaces).isEmpty else { return false }
        if isTrueFalse { return true }
        return !correctAnswer.trimmingCharacters(in: .whitespaces).isEmpty
            && wrongChoices.contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private func buildQuestion() -> ExtractedQuestionJson {
        let answers = isTrueFalse ? [tfAnswerIsTrue ? "True" : "False"] : [correctAnswer.trimmingCharacters(in: .whitespaces)]
        var choices = isTrueFalse
            ? ["True", "False"]
            : answers + wrongChoices.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        var seen = Set<String>()
        choices = choices.filter { seen.insert($0).inserted }
        return ExtractedQuestionJson(
            index: 1,
            entryId: "entry.hand_\(Int(Date().timeIntervalSince1970 * 1000))",
            question: questionText.trimmingCharacters(in: .whitespaces),
            type: QuestionType.multipleChoice.rawValue,
            required: true,
            choices: choices,
            answers: answers,
            answerStatus: AnswerStatus.found.rawValue,
            answerSource: "manual",
            feedback: whyText.trimmingCharacters(in: .whitespaces).isEmpty ? nil : whyText
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    store.pop()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(palette.ink)
                        .frame(width: 46, height: 46)
                        .background(palette.subtle)
                        .clipShape(Circle())
                }
                .buttonStyle(RecallPressStyle(pressedScale: 0.92))
                Spacer()
                Text("New question")
                    .font(RecallType.titleMedium)
                    .foregroundStyle(palette.ink)
                Spacer()
                Spacer().frame(width: 46)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 0) {
                        segment("Multiple choice", selected: !isTrueFalse) { isTrueFalse = false }
                        segment("True / false", selected: isTrueFalse) { isTrueFalse = true }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Exam title")
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.muted)
                        TextField("Custom Exam", text: $examTitle)
                            .font(RecallType.bodyMedium)
                            .padding(12)
                            .background(palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(palette.outline, lineWidth: 1)
                            )
                    }

                    Text("QUESTION")
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.muted)
                    TextEditor(text: $questionText)
                        .font(RecallType.bodyMedium)
                        .frame(minHeight: 90)
                        .padding(8)
                        .scrollContentBackground(.hidden)
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )

                    Text("CORRECT ANSWER · A")
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.onLimeContainer)

                    if isTrueFalse {
                        HStack(spacing: 10) {
                            tfButton("True", value: true)
                            tfButton("False", value: false)
                        }
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18, weight: .regular))
                                .foregroundStyle(palette.onLimeContainer)
                            TextField("The right choice", text: $correctAnswer)
                                .font(RecallType.bodyMedium)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(palette.limeContainer)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(palette.lime, lineWidth: 1.5)
                        )

                        Text("WRONG CHOICES · X")
                            .font(RecallType.labelSmall)
                            .foregroundStyle(palette.muted)

                        ForEach(wrongChoices.indices, id: \.self) { idx in
                            HStack(spacing: 8) {
                                TextField("Wrong option \(idx + 1)", text: Binding(
                                    get: { wrongChoices[idx] },
                                    set: { wrongChoices[idx] = $0 }
                                ))
                                .font(RecallType.bodyMedium)
                                if wrongChoices.count > 1 {
                                    Button {
                                        wrongChoices.remove(at: idx)
                                    } label: {
                                        Image(systemName: "xmark")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(palette.muted)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(12)
                            .background(palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(palette.outline, lineWidth: 1)
                            )
                        }

                        Button {
                            wrongChoices.append("")
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "plus")
                                    .font(.system(size: 15, weight: .regular))
                                Text("Add a choice")
                                    .font(RecallType.labelLarge)
                            }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(palette.ink)
                            .background(palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(palette.outline, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }

                    Text("WHY · W (OPTIONAL)")
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.muted)
                    TextField("Short explanation shown after answering", text: $whyText)
                        .font(RecallType.bodyMedium)
                        .padding(12)
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )
                }
                .padding(.vertical, 12)
            }

            VStack(spacing: 4) {
                Button {
                    store.appendSingleQuestion(buildQuestion(), newExamTitle: examTitle)
                } label: {
                    HStack(spacing: 6) {
                        Text("Add question")
                            .font(RecallType.titleMedium)
                        Image(systemName: "checkmark")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(Color.white)
                    .background(palette.primary.opacity(canSave ? 1 : 0.4))
                    .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())
                .disabled(!canSave)

                Button {
                    store.appendSingleQuestion(buildQuestion(), newExamTitle: examTitle)
                    questionText = ""
                    correctAnswer = ""
                    whyText = ""
                    wrongChoices = ["", ""]
                } label: {
                    Text("Save and add another")
                        .font(RecallType.labelLarge)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(palette.primary)
                }
                .buttonStyle(.plain)
                .disabled(!canSave)
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .background(palette.background.ignoresSafeArea())
    }

    private func segment(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(RecallType.labelLarge)
                .frame(maxWidth: .infinity, minHeight: 42)
                .foregroundStyle(selected ? Color.white : palette.ink)
                .background(selected ? palette.primary : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func tfButton(_ label: String, value: Bool) -> some View {
        let selected = tfAnswerIsTrue == value
        return Button {
            tfAnswerIsTrue = value
        } label: {
            HStack(spacing: 6) {
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 16, weight: .regular))
                }
                Text(label)
                    .font(RecallType.titleSmall)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(selected ? palette.onLimeContainer : palette.ink)
            .background(selected ? palette.limeContainer : palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(selected ? palette.lime : palette.outline, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Paste results page

struct PasteResultsView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var htmlInput = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    store.pop()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(palette.ink)
                        .frame(width: 46, height: 46)
                        .background(palette.subtle)
                        .clipShape(Circle())
                }
                .buttonStyle(RecallPressStyle(pressedScale: 0.92))
                Text("Paste results page")
                    .font(RecallType.titleLarge)
                    .foregroundStyle(palette.ink)
            }

            Text("Paste the text or HTML from your Google Forms View score page. Recall will pull out every Correct answer block locally on your phone.")
                .font(RecallType.bodyMedium)
                .foregroundStyle(palette.muted)
                .fixedSize(horizontal: false, vertical: true)

            TextEditor(text: $htmlInput)
                .font(RecallType.mono(12))
                .padding(8)
                .scrollContentBackground(.hidden)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

            Button {
                store.applyPastedResults(text: htmlInput)
            } label: {
                Text("Extract answers")
                    .font(RecallType.titleMedium)
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(Color.white)
                    .background(palette.primary.opacity(htmlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.4 : 1))
                    .clipShape(Capsule())
            }
            .buttonStyle(RecallPressStyle())
            .disabled(htmlInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(16)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .background(palette.background.ignoresSafeArea())
    }
}
