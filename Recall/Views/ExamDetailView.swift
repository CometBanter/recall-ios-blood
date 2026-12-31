import SwiftUI

struct ExamDetailView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showDeleteConfirm = false

    var body: some View {
        let s = store.strings
        let entity = store.activeExamEntity
        let result = store.activeResult
        let attempts = store.store.attempts.filter { $0.examId == entity?.id }.prefix(6)

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                Spacer()
                Button {
                    store.push(.jsonInspector)
                } label: {
                    Text("{ }")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(palette.ink)
                        .frame(width: 44, height: 44)
                        .background(palette.surface)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(palette.outline, lineWidth: 1))
                }
                .frame(minWidth: 48, minHeight: 48)
                .accessibilityLabel("Inspect JSON")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            if let result {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        RecallHeroCard {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    RecallStatusPill(
                                        text: s.questionsCount(result.payload.totalQuestions),
                                        background: .white.opacity(0.18),
                                        foreground: .white
                                    )
                                    RecallStatusPill(
                                        text: "\(result.payload.answersFound) keyed",
                                        background: RecallColors.acidLime,
                                        foreground: RecallColors.acidLimeInk
                                    )
                                }
                                BidiText(text: result.payload.title, font: .title2, weight: .black, color: .white)
                                if let desc = result.payload.description, !desc.isEmpty {
                                    BidiText(text: desc, font: .caption, color: .white.opacity(0.86), lineLimit: 3)
                                }
                            }
                        }

                        // Stats row
                        HStack(spacing: 12) {
                            statCard(
                                label: s.bestScore,
                                value: entity?.bestScorePct.map { "\($0)%" } ?? "—",
                                color: palette.onLimeContainer,
                                bg: palette.limeContainer
                            )
                            statCard(
                                label: s.stillMissed,
                                value: "\(entity?.missedIndices.count ?? 0)",
                                color: palette.onCoralContainer,
                                bg: palette.coralContainer
                            )
                        }

                        // Primary actions
                        Button {
                            store.startQuiz(onlyMissed: false)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "play.fill")
                                Text(s.startQuiz)
                            }
                        }
                        .buttonStyle(RecallPrimaryButtonStyle())

                        if let missed = entity?.missedIndices, !missed.isEmpty {
                            Button {
                                store.startQuiz(onlyMissed: true)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "arrow.counterclockwise")
                                    Text(s.practiceMissedBtn(missed.count))
                                }
                            }
                            .buttonStyle(RecallSecondaryButtonStyle())
                        }

                        // Quiz options
                        RecallCard(padding: 16) {
                            VStack(spacing: 12) {
                                Toggle("Shuffle questions", isOn: $store.quizState.shuffleQuestions)
                                Divider()
                                Toggle("Shuffle choices", isOn: $store.quizState.shuffleChoices)
                                Divider()
                                Toggle("Include ungraded questions", isOn: $store.quizState.includeUngraded)
                            }
                            .font(.subheadline.weight(.medium))
                            .tint(palette.primary)
                        }

                        // Tools: offline HTML export, JSON export, review, add question
                        RecallCard(padding: 16) {
                            VStack(spacing: 10) {
                                if let htmlUrl = store.exportHtmlUrl(for: result) {
                                    ShareLink(item: htmlUrl) {
                                        actionRow(icon: "doc.richtext.fill", title: s.exportHtml, subtitle: "Standalone offline quiz page")
                                    }
                                    .buttonStyle(.plain)
                                    Divider()
                                }
                                if let jsonUrl = store.exportJsonUrl(for: result) {
                                    ShareLink(item: jsonUrl) {
                                        actionRow(icon: "curlybraces", title: s.exportBtn + " JSON", subtitle: result.suggestedFileName)
                                    }
                                    .buttonStyle(.plain)
                                    Divider()
                                }
                                Button {
                                    store.isReadOnlyReview = false
                                    store.push(.reviewAnswers)
                                } label: {
                                    actionRow(icon: "checklist", title: s.checkTheAnswers, subtitle: "Tap any question to override its key")
                                }
                                .buttonStyle(.plain)
                                Divider()
                                Button {
                                    store.push(.newQuestion)
                                } label: {
                                    actionRow(icon: "plus.circle.fill", title: "Add a question", subtitle: "Append a manual question to this exam")
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        if !attempts.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(s.recentAttempts)
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(palette.ink)
                                ForEach(Array(attempts)) { a in
                                    RecallCard(padding: 14) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text("\(a.correctCount)/\(a.totalGradable) correct · \(a.elapsedSeconds)s")
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundStyle(palette.ink)
                                                Text(formatDate(a.timestampEpochMs))
                                                    .font(.caption)
                                                    .foregroundStyle(palette.muted)
                                            }
                                            Spacer()
                                            RecallStatusPill(
                                                text: "\(a.scorePct)%",
                                                background: a.scorePct >= 80 ? palette.limeContainer : palette.violetSoft,
                                                foreground: a.scorePct >= 80 ? palette.onLimeContainer : palette.onVioletSoft
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")
                                Text(s.deleteBtn)
                            }
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(palette.onCoralContainer)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(palette.coralContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .padding(.top, 4)
                    }
                    .padding(18)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
        .confirmationDialog("Delete this exam?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button(s.deleteBtn, role: .destructive) {
                if let id = entity?.id {
                    store.deleteExam(id)
                }
            }
            Button(s.cancel, role: .cancel) {}
        }
    }

    private func statCard(label: String, value: String, color: Color, bg: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(color.opacity(0.85))
            Text(value)
                .font(.title.weight(.black))
                .foregroundStyle(color)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func actionRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(palette.primary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(palette.ink)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(palette.muted)
                    .lineLimit(1)
            }
            Spacer()
            Image(systemName: "chevron.forward")
                .font(.caption.weight(.bold))
                .foregroundStyle(palette.muted)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func formatDate(_ epochMs: Int64) -> String {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .short
        return df.string(from: Date(timeIntervalSince1970: Double(epochMs) / 1000.0))
    }
}
