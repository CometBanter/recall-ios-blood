import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        let exams = store.filteredExams

        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Recall")
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(palette.primary)
                            .textCase(.uppercase)
                        Text(s.yourExams)
                            .font(.largeTitle.weight(.black))
                            .foregroundStyle(palette.ink)
                    }
                    Spacer()
                    RecallStatusPill(
                        text: "\(store.store.exams.count)",
                        background: palette.violetSoft,
                        foreground: palette.onVioletSoft,
                        systemImage: "doc.text.fill"
                    )
                }

                if let resume = store.resumeExam, store.librarySearch.isEmpty {
                    RecallHeroCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(s.continueWhereLeftOff)
                                .font(.caption2.weight(.heavy))
                                .foregroundStyle(RecallColors.acidLime)
                                .tracking(0.8)
                            BidiText(text: resume.title, font: .title3, weight: .bold, color: .white, lineLimit: 2)
                            HStack(spacing: 12) {
                                Text("Q\(resume.lastResumeIndex + 1) / \(resume.totalQuestions)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.white.opacity(0.85))
                                Spacer()
                                Button {
                                    store.openExam(resume)
                                    store.startQuiz(resumeIndex: resume.lastResumeIndex)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "play.fill")
                                            .font(.caption)
                                        Text(s.resume)
                                            .font(.subheadline.weight(.bold))
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(RecallColors.acidLime)
                                    .foregroundStyle(RecallColors.acidLimeInk)
                                    .clipShape(Capsule())
                                }
                                .frame(minHeight: 44)
                            }
                        }
                    }
                }

                // Search bar
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(palette.muted)
                    TextField("Search exams…", text: $store.librarySearch)
                        .textFieldStyle(.plain)
                        .foregroundStyle(palette.ink)
                    if !store.librarySearch.isEmpty {
                        Button {
                            store.librarySearch = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(palette.muted)
                        }
                        .frame(minWidth: 36, minHeight: 36)
                        .accessibilityLabel("Clear search")
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                // Sort & filter pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        filterChip(
                            title: store.missedOnlyFilter ? s.missedOnly : s.allExams,
                            active: store.missedOnlyFilter,
                            icon: store.missedOnlyFilter ? "exclamationmark.triangle.fill" : "square.grid.2x2"
                        ) {
                            store.missedOnlyFilter.toggle()
                        }
                        sortChip(.recent, label: s.sortRecent)
                        sortChip(.name, label: s.sortName)
                        sortChip(.score, label: s.sortScore)
                    }
                }

                if exams.isEmpty {
                    RecallCard(padding: 26) {
                        VStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(palette.violetSoft)
                                    .frame(width: 64, height: 64)
                                Image(systemName: "books.vertical.fill")
                                    .font(.title2)
                                    .foregroundStyle(palette.primary)
                            }
                            Text(store.store.exams.isEmpty ? s.noExamsTitle : "No matching exams")
                                .font(.title3.weight(.bold))
                                .foregroundStyle(palette.ink)
                            Text(store.store.exams.isEmpty ? s.noExamsBody : "Try clearing your search or filter.")
                                .font(.subheadline)
                                .foregroundStyle(palette.muted)
                                .multilineTextAlignment(.center)
                            if store.store.exams.isEmpty {
                                Button(s.addFirstExam) {
                                    store.switchTab(.importTab)
                                }
                                .buttonStyle(RecallPrimaryButtonStyle())
                                .padding(.top, 4)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(exams) { exam in
                            Button {
                                store.openExam(exam)
                            } label: {
                                examCard(exam, s: s)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 108)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
    }

    private func filterChip(title: String, active: Bool, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon).font(.caption2.weight(.bold))
                Text(title).font(.caption.weight(.bold))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(active ? palette.coralContainer : palette.surface)
            .foregroundStyle(active ? palette.onCoralContainer : palette.ink)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(active ? Color.clear : palette.outline, lineWidth: 1))
        }
        .frame(minHeight: 44)
    }

    private func sortChip(_ option: LibrarySort, label: String) -> some View {
        let active = store.librarySort == option
        return Button {
            store.librarySort = option
        } label: {
            Text(label)
                .font(.caption.weight(.bold))
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(active ? palette.primary : palette.surface)
                .foregroundStyle(active ? .white : palette.ink)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(active ? Color.clear : palette.outline, lineWidth: 1))
        }
        .frame(minHeight: 44)
    }

    private func examCard(_ exam: FormExportEntity, s: RecallStrings) -> some View {
        let missing = max(0, exam.totalQuestions - exam.answersFound)
        return RecallCard(padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    BidiText(text: exam.title, font: .headline, weight: .bold, color: palette.ink, lineLimit: 2)
                    if let best = exam.bestScorePct {
                        RecallStatusPill(
                            text: "\(best)%",
                            background: best >= 80 ? palette.limeContainer : palette.violetSoft,
                            foreground: best >= 80 ? palette.onLimeContainer : palette.onVioletSoft
                        )
                    }
                }

                HStack(spacing: 8) {
                    RecallStatusPill(
                        text: s.questionsCount(exam.totalQuestions),
                        background: palette.subtle,
                        foreground: palette.muted
                    )
                    if missing > 0 {
                        RecallStatusPill(
                            text: s.missingAnswers(missing),
                            background: palette.coralContainer,
                            foreground: palette.onCoralContainer,
                            systemImage: "exclamationmark.circle.fill"
                        )
                    }
                    if !exam.missedIndices.isEmpty {
                        RecallStatusPill(
                            text: s.toReview(exam.missedIndices.count),
                            background: palette.skyContainer,
                            foreground: palette.onSkyContainer
                        )
                    }
                }

                HStack {
                    if exam.attemptCount == 0 {
                        Text(s.noAttemptsYet)
                            .font(.caption)
                            .foregroundStyle(palette.muted)
                    } else {
                        Text("\(exam.attemptCount) attempt\(exam.attemptCount == 1 ? "" : "s")")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.muted)
                    }
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(palette.muted)
                }
            }
        }
    }
}
