import SwiftUI

struct ReviewAnswersView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var editingQuestion: ExtractedQuestionJson? = nil

    var body: some View {
        let s = store.strings
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.checkTheAnswers)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(palette.ink)
                    if let res = store.activeResult {
                        Text("\(res.payload.answersFound) / \(res.payload.totalQuestions) answers found")
                            .font(.caption)
                            .foregroundStyle(palette.muted)
                    }
                }
                Spacer()
                Button {
                    store.push(.jsonInspector)
                } label: {
                    Text("{ }")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(palette.primary)
                        .frame(width: 44, height: 44)
                        .background(palette.violetSoft)
                        .clipShape(Circle())
                }
                .frame(minWidth: 48, minHeight: 48)
                .accessibilityLabel("Inspect JSON")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            if let res = store.activeResult {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        RecallCard(padding: 14) {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(res.payload.statusMessage)
                                    .font(.subheadline)
                                    .foregroundStyle(palette.ink)
                                Button {
                                    store.openScoreBrowser(fromExamDetail: true)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "safari.fill")
                                        Text("Open Score Page Browser")
                                    }
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(palette.primary)
                                }
                                .frame(minHeight: 36)
                            }
                        }

                        ForEach(res.payload.questions) { q in
                            Button {
                                editingQuestion = q
                            } label: {
                                RecallCard(padding: 16) {
                                    VStack(alignment: .leading, spacing: 8) {
                                        HStack {
                                            Text("Q\(q.index)")
                                                .font(.caption.weight(.heavy))
                                                .foregroundStyle(palette.primary)
                                            Spacer()
                                            if q.answers.isEmpty {
                                                RecallStatusPill(
                                                    text: s.setAnswer,
                                                    background: palette.coralContainer,
                                                    foreground: palette.onCoralContainer
                                                )
                                            } else {
                                                RecallStatusPill(
                                                    text: "Saved",
                                                    background: palette.limeContainer,
                                                    foreground: palette.onLimeContainer,
                                                    systemImage: "checkmark"
                                                )
                                            }
                                        }
                                        BidiText(text: q.question, font: .subheadline, weight: .bold, color: palette.ink)
                                        if !q.answers.isEmpty {
                                            BidiText(
                                                text: q.answers.joined(separator: " • "),
                                                font: .caption,
                                                weight: .semibold,
                                                color: palette.onLimeContainer
                                            )
                                        }
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }

                        Button("Done — open exam") {
                            store.path = [.examDetail]
                            store.activeTab = .library
                        }
                        .buttonStyle(RecallPrimaryButtonStyle())
                        .padding(.top, 6)
                    }
                    .padding(18)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .sheet(item: $editingQuestion) { q in
            ManualAnswerSheet(question: q) { newAnswers in
                store.updateManualAnswer(questionIndex: q.index, newAnswers: newAnswers)
            }
        }
    }
}
