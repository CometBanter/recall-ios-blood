import SwiftUI

struct ManualAnswerSheet: View {
    @Environment(\.recallPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let question: ExtractedQuestionJson
    let onSave: ([String]) -> Void

    @State private var selectedChoices: Set<String> = []
    @State private var typedAnswer: String = ""

    private var hasChoices: Bool {
        !question.choices.isEmpty &&
            question.type != QuestionType.shortAnswer.rawValue &&
            question.type != QuestionType.paragraph.rawValue
    }

    private var isMulti: Bool {
        question.type == QuestionType.checkboxes.rawValue || question.type == QuestionType.checkboxGrid.rawValue
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    BidiText(text: question.question, font: .headline, weight: .bold, color: palette.ink)

                    if hasChoices {
                        VStack(spacing: 10) {
                            ForEach(question.choices, id: \.self) { choice in
                                let picked = selectedChoices.contains(choice)
                                Button {
                                    if isMulti {
                                        if picked { selectedChoices.remove(choice) }
                                        else { selectedChoices.insert(choice) }
                                    } else {
                                        selectedChoices = [choice]
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: picked
                                              ? (isMulti ? "checkmark.square.fill" : "checkmark.circle.fill")
                                              : (isMulti ? "square" : "circle"))
                                            .foregroundStyle(picked ? palette.primary : palette.muted)
                                        BidiText(text: choice, font: .subheadline, weight: picked ? .semibold : .regular, color: palette.ink)
                                    }
                                    .padding(14)
                                    .background(picked ? palette.violetSoft : palette.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(picked ? palette.primary : palette.outline, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    } else {
                        TextField("Correct answer", text: $typedAnswer)
                            .textFieldStyle(.plain)
                            .padding(14)
                            .background(palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(palette.outline, lineWidth: 1)
                            )
                    }

                    Button("Save answer") {
                        if hasChoices {
                            onSave(question.choices.filter { selectedChoices.contains($0) })
                        } else {
                            let trimmed = typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
                            onSave(trimmed.isEmpty ? [] : [trimmed])
                        }
                        dismiss()
                    }
                    .buttonStyle(RecallPrimaryButtonStyle())

                    if !question.answers.isEmpty {
                        Button("Clear answer") {
                            onSave([])
                            dismiss()
                        }
                        .buttonStyle(RecallSecondaryButtonStyle())
                    }
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Set answer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear {
            selectedChoices = Set(question.answers)
            typedAnswer = question.answers.first ?? ""
        }
    }
}
