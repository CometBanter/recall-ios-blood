import SwiftUI

struct QuizRunnerView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        let qs = store.quizState
        let total = qs.items.count
        let item = qs.currentItem

        VStack(spacing: 0) {
            // Top bar
            HStack(spacing: 12) {
                RecallCircleBackButton(systemName: "xmark") {
                    store.pauseAndExitQuiz()
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(qs.currentIndex + 1) / \(max(1, total))")
                        .font(.subheadline.weight(.black))
                        .foregroundStyle(palette.ink)
                    Text(qs.quizTitle)
                        .font(.caption)
                        .foregroundStyle(palette.muted)
                        .lineLimit(1)
                }
                Spacer()
                if qs.gradableCount > 0 {
                    RecallStatusPill(
                        text: "\(qs.correctCount) ✓",
                        background: palette.limeContainer,
                        foreground: palette.onLimeContainer
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.subtle)
                    Capsule()
                        .fill(palette.primary)
                        .frame(width: geo.size.width * CGFloat(qs.currentIndex + 1) / CGFloat(max(1, total)))
                        .animation(.easeOut(duration: 0.2), value: qs.currentIndex)
                }
            }
            .frame(height: 7)
            .padding(.horizontal, 18)
            .padding(.bottom, 12)

            if let item {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(spacing: 8) {
                            RecallStatusPill(
                                text: questionTypeLabel(item.source, s: s),
                                background: palette.violetSoft,
                                foreground: palette.onVioletSoft
                            )
                            RecallStatusPill(
                                text: item.isGradable ? s.onePoint : s.unscored,
                                background: palette.subtle,
                                foreground: palette.muted
                            )
                        }

                        BidiText(
                            text: item.source.question,
                            font: .title3,
                            weight: .bold,
                            color: palette.ink
                        )
                        .padding(.vertical, 4)

                        if QuizEngine.isChoiceBased(item.source) {
                            let isRtl = BidiHelper.isRtlText(item.source.question) ||
                                item.displayChoices.contains(where: BidiHelper.isRtlText)
                            VStack(spacing: 10) {
                                ForEach(Array(item.displayChoices.enumerated()), id: \.offset) { idx, choice in
                                    choiceButton(item: item, idx: idx, choice: choice, isRtl: isRtl)
                                }
                            }
                        } else {
                            let binding = Binding<String>(
                                get: { store.quizState.currentItem?.userTextAnswer ?? "" },
                                set: { store.updateShortAnswer($0) }
                            )
                            TextField(s.yourAnswerLabel, text: binding)
                                .disabled(item.isChecked)
                                .padding(16)
                                .background(palette.surface)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(palette.outline, lineWidth: 1.5)
                                )
                        }

                        if item.isChecked && store.settings.showAnswerImmediately {
                            feedbackCard(item: item, s: s)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                }

                // Footer controls
                VStack(spacing: 10) {
                    if !item.isChecked {
                        HStack(spacing: 10) {
                            if qs.currentIndex > 0 {
                                Button("Back") { store.goBackQuiz() }
                                    .buttonStyle(RecallSecondaryButtonStyle())
                                    .frame(maxWidth: 110)
                            }
                            Button(s.checkBtn) {
                                store.checkCurrentQuestion(giveUp: false)
                            }
                            .buttonStyle(RecallPrimaryButtonStyle())
                            .disabled(!QuizEngine.hasUserInput(item))
                        }
                        if item.isGradable {
                            Button(s.iDontKnow) {
                                store.checkCurrentQuestion(giveUp: true)
                            }
                            .font(.caption.weight(.bold))
                            .foregroundStyle(palette.muted)
                            .frame(minHeight: 36)
                        }
                    } else {
                        Button(qs.currentIndex + 1 >= total ? s.seeResults : s.nextQuestion) {
                            store.advanceQuiz()
                        }
                        .buttonStyle(RecallPrimaryButtonStyle())
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(palette.surface)
                .overlay(Divider(), alignment: .top)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func choiceButton(item: QuizQuestionItem, idx: Int, choice: String, isRtl: Bool) -> some View {
        let selected = item.userSelections.contains(choice)
        let showResult = item.isChecked && store.settings.showAnswerImmediately
        let isCorrectAnswer = item.source.answers.contains { QuizEngine.normalize($0) == QuizEngine.normalize(choice) }

        let bg: Color
        let border: Color
        let badgeBg: Color
        let badgeFg: Color
        if showResult && isCorrectAnswer {
            bg = palette.limeContainer
            border = Color(hex: 0x6EA100)
            badgeBg = Color(hex: 0x6EA100)
            badgeFg = .white
        } else if showResult && selected && !isCorrectAnswer {
            bg = palette.coralContainer
            border = palette.onCoralContainer
            badgeBg = palette.onCoralContainer
            badgeFg = .white
        } else if selected {
            bg = palette.violetSoft
            border = palette.primary
            badgeBg = palette.primary
            badgeFg = .white
        } else {
            bg = palette.surface
            border = palette.outline
            badgeBg = palette.subtle
            badgeFg = palette.ink
        }

        let letter: String = isRtl
            ? BidiHelper.arabicChoiceLetter(idx)
            : String(UnicodeScalar(0x41 + (idx % 26)) ?? "A")

        return Button {
            store.toggleChoice(choice)
        } label: {
            HStack(spacing: 12) {
                Text(letter)
                    .font(.caption.weight(.black))
                    .foregroundStyle(badgeFg)
                    .frame(width: 32, height: 32)
                    .background(badgeBg)
                    .clipShape(Circle())
                BidiText(text: choice, font: .subheadline, weight: selected ? .semibold : .regular, color: palette.ink)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(border, lineWidth: selected || (showResult && isCorrectAnswer) ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(item.isChecked)
    }

    private func feedbackCard(item: QuizQuestionItem, s: RecallStrings) -> some View {
        let isOk = item.isCorrect == true
        return VStack(alignment: .leading, spacing: 6) {
            if !item.isGradable {
                Text("Recorded (ungraded question)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(palette.onSkyContainer)
            } else if isOk {
                Label(s.correctBadge, systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.black))
                    .foregroundStyle(palette.onLimeContainer)
            } else {
                Text("\(s.correctBadge): \(item.source.answers.joined(separator: ", "))")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(palette.onCoralContainer)
            }
            if let why = item.source.feedback, !why.isEmpty {
                BidiText(text: "\(s.whyLabel): \(why)", font: .caption, color: palette.ink)
            }
            if !isOk && item.isGradable {
                Text(s.wrongSavedNote)
                    .font(.caption2)
                    .foregroundStyle(palette.muted)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(item.isGradable ? (isOk ? palette.limeContainer : palette.coralContainer) : palette.skyContainer)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func questionTypeLabel(_ q: ExtractedQuestionJson, s: RecallStrings) -> String {
        if QuizEngine.isMultiSelect(q) { return s.multiSelect }
        if QuizEngine.isChoiceBased(q) { return s.multipleChoice }
        return s.shortAnswer
    }
}

struct QuizResultsView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        let qs = store.quizState
        let missed = store.lastRunMissedItems

        ScrollView {
            VStack(spacing: 18) {
                RecallHeroCard {
                    VStack(spacing: 8) {
                        if store.lastRunIsPersonalBest {
                            RecallStatusPill(
                                text: s.personalBest,
                                background: RecallColors.acidLime,
                                foreground: RecallColors.acidLimeInk,
                                systemImage: "trophy.fill"
                            )
                        }
                        Text("\(store.lastRunScorePct)%")
                            .font(.system(size: 64, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text(qs.quizTitle)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }

                HStack(spacing: 10) {
                    miniStat(s.timeLabel, "\(qs.elapsedSeconds)s")
                    miniStat(s.answeredLabel, "\(qs.correctCount)/\(qs.gradableCount)")
                    miniStat(s.missedLabel, "\(missed.count)")
                }

                if !missed.isEmpty {
                    Button(s.reviewMissedBtn(missed.count)) {
                        store.push(.quizMissed)
                    }
                    .buttonStyle(RecallPrimaryButtonStyle(fill: palette.coralContainer, ink: palette.onCoralContainer))

                    Button(s.retryMissedBtn(missed.count)) {
                        let idxs = Set(missed.map { $0.source.index })
                        store.startQuiz(customIndices: idxs)
                    }
                    .buttonStyle(RecallSecondaryButtonStyle())
                }

                Button(s.practiceAgain) {
                    store.startQuiz(onlyMissed: false)
                }
                .buttonStyle(RecallPrimaryButtonStyle())

                Button(s.backToExam) {
                    store.path = [.examDetail]
                }
                .buttonStyle(RecallSecondaryButtonStyle())
            }
            .padding(20)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func miniStat(_ label: String, _ value: String) -> some View {
        RecallCard(padding: 14) {
            VStack(spacing: 4) {
                Text(value)
                    .font(.title3.weight(.black))
                    .foregroundStyle(palette.ink)
                Text(label)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(palette.muted)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct QuizMissedView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        let missed = store.lastRunMissedItems

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                Text(s.missedTitle(missed.count))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(palette.ink)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(missed) { item in
                        RecallCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 10) {
                                BidiText(text: item.source.question, font: .subheadline, weight: .bold, color: palette.ink)
                                let yours = item.userSelections.isEmpty ? item.userTextAnswer : item.userSelections.joined(separator: ", ")
                                HStack {
                                    Text(s.youBox)
                                        .font(.caption2.weight(.black))
                                        .foregroundStyle(palette.onCoralContainer)
                                    BidiText(text: yours.isEmpty ? "—" : yours, font: .caption, color: palette.onCoralContainer)
                                }
                                .padding(10)
                                .background(palette.coralContainer)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                HStack {
                                    Text(s.correctBadge)
                                        .font(.caption2.weight(.black))
                                        .foregroundStyle(palette.onLimeContainer)
                                    BidiText(text: item.source.answers.joined(separator: ", "), font: .caption, weight: .semibold, color: palette.onLimeContainer)
                                }
                                .padding(10)
                                .background(palette.limeContainer)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                if let why = item.source.feedback, !why.isEmpty {
                                    BidiText(text: "\(s.whyQuestion) \(why)", font: .caption, color: palette.muted)
                                }
                            }
                        }
                    }

                    Button(s.practiceThese(missed.count)) {
                        let idxs = Set(missed.map { $0.source.index })
                        store.startQuiz(customIndices: idxs)
                    }
                    .buttonStyle(RecallPrimaryButtonStyle())
                }
                .padding(18)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }
}
