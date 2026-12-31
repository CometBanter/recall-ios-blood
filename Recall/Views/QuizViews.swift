import SwiftUI

struct QuizRunnerView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var flagged: Set<Int> = []
    @State private var showHint = false

    private var session: QuizSessionState { store.quizState }

    private var total: Int { max(session.items.count, 1) }
    private var currentNumber: Int { min(max(session.currentIndex + 1, 1), total) }

    var body: some View {
        let s = store.strings
        let item = session.currentItem
        let progress = CGFloat(currentNumber) / CGFloat(total)

        VStack(spacing: 0) {
            HStack {
                Button {
                    RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
                    store.pauseAndExitQuiz()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(palette.ink)
                        .frame(width: 48, height: 48)
                        .background(palette.subtle)
                        .clipShape(Circle())
                }
                .buttonStyle(RecallPressStyle(pressedScale: 0.92))

                Spacer()
                Text("\(currentNumber) / \(total)")
                    .font(RecallType.titleMedium)
                    .foregroundStyle(palette.ink)
                Spacer()

                let isFlagged = item.map { flagged.contains($0.source.index) } ?? false
                Button {
                    RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
                    if let item {
                        if isFlagged { flagged.remove(item.source.index) }
                        else { flagged.insert(item.source.index) }
                    }
                } label: {
                    Image(systemName: isFlagged ? "flag.fill" : "flag")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(isFlagged ? palette.onCoralContainer : palette.ink)
                        .frame(width: 48, height: 48)
                        .background(isFlagged ? palette.coralContainer : palette.subtle)
                        .clipShape(Circle())
                }
                .buttonStyle(RecallPressStyle(pressedScale: 0.92))
            }

            Spacer().frame(height: 10)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.subtle)
                    Capsule()
                        .fill(palette.primary)
                        .frame(width: geo.size.width * min(max(progress, 0), 1))
                }
            }
            .frame(height: 6)
            .animation(.spring(response: 0.45, dampingFraction: 0.85), value: currentNumber)

            Spacer().frame(height: 12)

            if let item {
                questionBody(item, s: s)
            } else {
                Spacer()
                Text("No questions available.")
                    .foregroundStyle(palette.muted)
                Spacer()
            }

            Spacer().frame(height: 8)

            if let item {
                bottomBar(item, s: s)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .background(palette.background.ignoresSafeArea())
        .onChange(of: session.currentIndex) { _ in showHint = false }
    }

    // MARK: - Question body

    private func questionBody(_ item: QuizQuestionItem, s: RecallStrings) -> some View {
        let isTF = isTrueFalse(item)
        let isChoice = QuizEngine.isChoiceBased(item.source)
        let isMulti = QuizEngine.isMultiSelect(item.source)
        let questionIsRtl = BidiHelper.isRtlText(item.source.question) ||
            item.displayChoices.contains { BidiHelper.isRtlText($0) }
        let expected = Set(item.source.answers.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        let hasHint = !(item.source.feedback ?? "").isEmpty

        return ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Text(typeBadge(item, s: s))
                        .font(RecallType.labelMedium)
                        .foregroundStyle(isTF ? palette.onLimeContainer : palette.onVioletSoft)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(isTF ? palette.limeContainer : palette.violetSoft)
                        .clipShape(Capsule())
                    Text(item.isGradable ? s.onePoint : s.unscored)
                        .font(RecallType.labelMedium)
                        .foregroundStyle(palette.muted)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(palette.subtle)
                        .clipShape(Capsule())
                }

                BidiText(
                    text: item.source.question,
                    font: RecallType.headlineSmall,
                    color: palette.ink
                )
                .padding(.top, 4)
                .padding(.bottom, 6)

                if isChoice {
                    ForEach(Array(item.displayChoices.enumerated()), id: \.offset) { idx, choice in
                        optionCard(
                            item: item,
                            idx: idx,
                            choice: choice,
                            isTF: isTF,
                            isMulti: isMulti,
                            questionIsRtl: questionIsRtl,
                            expected: expected,
                            s: s
                        )
                    }
                } else {
                    textAnswerField(item, questionIsRtl: questionIsRtl, s: s)
                }

                if isTF && !item.isChecked && store.settings.hapticsEnabled {
                    HStack(spacing: 8) {
                        Image(systemName: "iphone.radiowaves.left.and.right")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(palette.muted)
                        Text(s.hapticTip)
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 4)
                    .padding(.leading, 4)
                }

                if !item.isChecked {
                    hintStrip(item, s: s)
                } else if store.settings.showAnswerImmediately {
                    whyCard(item, s: s, hasHint: hasHint)
                }
            }
            .padding(.top, 6)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func optionCard(
        item: QuizQuestionItem,
        idx: Int,
        choice: String,
        isTF: Bool,
        isMulti: Bool,
        questionIsRtl: Bool,
        expected: Set<String>,
        s: RecallStrings
    ) -> some View {
        let isSelected = item.userSelections.contains { $0.caseInsensitiveCompare(choice) == .orderedSame }
        let isCorrectOption = expected.contains(choice.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
        let isRevealed = item.isChecked && store.settings.showAnswerImmediately
        let isCorrectHighlight = isRevealed && item.isGradable && isCorrectOption
        let isWrongSelected = isRevealed && item.isGradable && isSelected && !isCorrectOption
        let forceRtl = questionIsRtl || BidiHelper.isRtlText(choice)

        let bg: Color = isCorrectHighlight ? palette.limeContainer
            : (isWrongSelected ? palette.coralContainer
               : (isSelected && !isTF ? palette.primary : palette.surface))
        let border: Color = isCorrectHighlight ? palette.lime
            : (isWrongSelected ? palette.coral : (isSelected ? palette.primary : palette.outline))
        let textColor: Color = isCorrectHighlight ? palette.onLimeContainer
            : (isWrongSelected ? palette.onCoralContainer
               : (isSelected && !isTF ? .white
                  : (isRevealed && !isSelected && !isCorrectOption ? palette.muted.opacity(0.72) : palette.ink)))
        let badgeBg: Color = isCorrectHighlight ? palette.lime
            : (isWrongSelected ? palette.coral
               : (isSelected && !isTF ? Color.white.opacity(0.22)
                  : (isSelected && isTF ? palette.violetSoft : palette.subtle)))
        let badgeFg: Color = isCorrectHighlight ? palette.onLimeContainer
            : (isWrongSelected ? palette.onCoralContainer
               : (isSelected && !isTF ? .white
                  : (isSelected && isTF ? palette.onVioletSoft : palette.muted)))

        let label: String? = isTF ? nil
            : (questionIsRtl || BidiHelper.isRtlText(choice)
               ? BidiHelper.arabicChoiceLetter(idx)
               : String(UnicodeScalar(UInt8(65 + idx % 26))))

        return Button {
            guard !item.isChecked else { return }
            RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
            if isMulti { store.toggleChoice(choice) } else {
                store.toggleChoice(choice)
            }
        } label: {
            HStack(spacing: 14) {
                Group {
                    if isTF {
                        Image(systemName: isPositiveTrue(choice) ? "checkmark" : "xmark")
                            .font(.system(size: 18, weight: .semibold))
                    } else {
                        Text(label ?? "")
                            .font(RecallType.titleSmall)
                    }
                }
                .foregroundStyle(badgeFg)
                .frame(width: isTF ? 42 : 36, height: isTF ? 42 : 36)
                .background(badgeBg)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                BidiText(
                    text: choice,
                    font: isTF ? RecallType.titleMedium : RecallType.bodyLarge,
                    color: textColor
                )
                .environment(\.layoutDirection, forceRtl ? .rightToLeft : .leftToRight)

                if isCorrectHighlight {
                    HStack(spacing: 4) {
                        Text(s.correctBadge)
                            .font(RecallType.labelSmall)
                            .foregroundStyle(palette.onLimeContainer)
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(palette.onLimeContainer)
                    }
                } else if isWrongSelected {
                    HStack(spacing: 4) {
                        Text(s.yoursBadge)
                            .font(RecallType.labelSmall)
                            .foregroundStyle(palette.onCoralContainer)
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(palette.onCoralContainer)
                    }
                } else if isSelected && !isRevealed {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 19, weight: .regular))
                        .foregroundStyle(isTF ? palette.primary : Color.white)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, isTF ? 18 : 14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(border, lineWidth: (isSelected || isCorrectHighlight || isWrongSelected) ? 2 : 1)
            )
        }
        .buttonStyle(RecallPressStyle(pressedScale: 0.975))
    }

    private func textAnswerField(_ item: QuizQuestionItem, questionIsRtl: Bool, s: RecallStrings) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(s.yourAnswerLabel)
                    .font(RecallType.bodySmall)
                    .foregroundStyle(palette.muted)
                TextField("…", text: Binding(
                    get: { item.userTextAnswer },
                    set: { if !item.isChecked { store.updateShortAnswer($0) } }
                ))
                .font(RecallType.bodyLarge)
                .foregroundStyle(palette.ink)
                .textInputAutocapitalization(.never)
                .disabled(item.isChecked)
                .environment(\.layoutDirection, questionIsRtl ? .rightToLeft : .leftToRight)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )

            if item.isChecked && store.settings.showAnswerImmediately && item.isGradable {
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.correctBadge)
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.onLimeContainer)
                    BidiText(
                        text: item.source.answers.joined(separator: " / "),
                        font: RecallType.bodyLarge,
                        color: palette.onLimeContainer
                    )
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.limeContainer)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(palette.lime, lineWidth: 1.5)
                )
            }
        }
    }

    private func hintStrip(_ item: QuizQuestionItem, s: RecallStrings) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "lightbulb")
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(palette.muted)
            BidiText(
                text: showHint
                    ? ((item.source.feedback?.isEmpty == false ? item.source.feedback! : s.hintPrompt))
                    : s.hintPrompt,
                font: RecallType.bodySmall,
                color: palette.muted
            )
            Button {
                RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
                showHint.toggle()
            } label: {
                Text(showHint ? s.hideBtn : s.showBtn)
                    .font(RecallType.labelLarge)
                    .foregroundStyle(palette.primary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.subtle)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func whyCard(_ item: QuizQuestionItem, s: RecallStrings, hasHint: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "lightbulb")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(palette.primary)
                Text(s.whyLabel)
                    .font(RecallType.labelSmall)
                    .foregroundStyle(palette.primary)
            }
            BidiText(
                text: hasHint
                    ? (item.source.feedback ?? "")
                    : (item.isGradable ? item.source.answers.joined(separator: ", ") : s.unscored),
                font: RecallType.bodyMedium,
                color: palette.ink
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }

    // MARK: - Bottom bar

    private func bottomBar(_ item: QuizQuestionItem, s: RecallStrings) -> some View {
        let hasInput = QuizEngine.hasUserInput(item)
        let isLast = session.currentIndex >= session.items.count - 1
        let isTF = isTrueFalse(item)

        return VStack(spacing: 8) {
            if !item.isChecked {
                HStack(spacing: 10) {
                    if !isTF {
                        Button {
                            RecallHaptics.errorBuzz(enabled: store.settings.hapticsEnabled)
                            store.checkCurrentQuestion(giveUp: true)
                        } label: {
                            Text(s.iDontKnow)
                                .font(RecallType.titleMedium)
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .foregroundStyle(palette.ink)
                                .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                        }
                        .buttonStyle(RecallPressStyle())
                    }

                    Button {
                        let expected = QuizEngine.evaluateAnswer(item)
                        if expected == false {
                            RecallHaptics.errorBuzz(enabled: store.settings.hapticsEnabled)
                        } else if expected == true {
                            RecallHaptics.success(enabled: store.settings.hapticsEnabled)
                        } else {
                            RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
                        }
                        store.checkCurrentQuestion()
                    } label: {
                        HStack(spacing: 6) {
                            Text(s.checkBtn)
                                .font(RecallType.titleMedium)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .foregroundStyle(Color.white)
                        .background(palette.primary.opacity(hasInput || !item.isGradable ? 1 : 0.4))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())
                    .disabled(!(hasInput || !item.isGradable))
                }
            } else {
                Button {
                    RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
                    if isLast {
                        store.finishQuiz()
                    } else {
                        store.advanceQuiz()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text(isLast ? s.seeResults : s.nextQuestion)
                            .font(RecallType.titleMedium)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(Color.white)
                    .background(palette.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())

                if item.isCorrect == false {
                    Text(s.wrongSavedNote)
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.muted)
                }
            }
        }
        .padding(.bottom, 12)
    }

    // MARK: - Helpers

    private func isTrueFalse(_ item: QuizQuestionItem) -> Bool {
        let choices = item.displayChoices
        guard choices.count == 2 else { return false }
        let lower = choices.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        let hasTrue = lower.contains { $0 == "true" || $0 == "صح" || $0 == "yes" }
        let hasFalse = lower.contains { $0 == "false" || $0 == "خطأ" || $0 == "no" }
        return hasTrue && hasFalse
    }

    private func isPositiveTrue(_ choice: String) -> Bool {
        let lower = choice.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return lower == "true" || lower == "صح" || lower == "yes"
    }

    private func typeBadge(_ item: QuizQuestionItem, s: RecallStrings) -> String {
        if isTrueFalse(item) { return s.trueFalse }
        switch item.source.type {
        case QuestionType.checkboxes.rawValue: return s.multiSelect
        case QuestionType.multipleChoice.rawValue, QuestionType.dropdown.rawValue: return s.multipleChoice
        case QuestionType.shortAnswer.rawValue, QuestionType.paragraph.rawValue: return s.shortAnswer
        default: return s.multipleChoice
        }
    }
}
