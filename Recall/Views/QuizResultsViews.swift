import SwiftUI

struct QuizResultsView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    private var session: QuizSessionState { store.quizState }

    private func isTF(_ item: QuizQuestionItem) -> Bool {
        let choices = item.displayChoices
        guard choices.count == 2 else { return false }
        let lower = choices.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        return lower.contains { $0 == "true" || $0 == "صح" || $0 == "yes" }
            && lower.contains { $0 == "false" || $0 == "خطأ" || $0 == "no" }
    }

    private func formatDuration(_ seconds: Int) -> String {
        let safe = max(seconds, 0)
        return String(format: "%d:%02d", safe / 60, safe % 60)
    }

    var body: some View {
        let s = store.strings
        let isRtl = s.isRtl
        let gradable = session.gradableCount
        let correct = session.correctCount
        let wrong = session.wrongCount
        let pct = gradable > 0 ? Int((Double(correct) / Double(gradable) * 100).rounded(.down)) : 100

        let mcItems = session.items.filter { $0.isGradable && !isTF($0) }
        let tfItems = session.items.filter { $0.isGradable && isTF($0) }
        let mcCorrect = mcItems.filter { $0.isCorrect == true }.count
        let tfCorrect = tfItems.filter { $0.isCorrect == true }.count
        let missed = session.items.filter { $0.isGradable && $0.isCorrect == false }

        VStack(spacing: 0) {
            HStack {
                Button {
                    store.popToRoot()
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
                Text(s.resultsTitle)
                    .font(RecallType.titleMedium)
                    .foregroundStyle(palette.ink)
                Spacer()
                Spacer().frame(width: 48)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    RecallHeroCard {
                        VStack(alignment: .leading, spacing: 18) {
                            HStack(spacing: 18) {
                                RecallScoreRing(
                                    percentage: pct,
                                    subtitle: isRtl ? "\(correct) من \(gradable)" : "\(correct) of \(gradable)",
                                    useLimeAccent: true,
                                    onDarkSurface: true,
                                    size: 124,
                                    strokeWidth: 10
                                )
                                VStack(alignment: .leading, spacing: 8) {
                                    if store.lastRunIsPersonalBest {
                                        HStack(spacing: 4) {
                                            Image(systemName: "trophy")
                                                .font(.system(size: 12, weight: .regular))
                                            Text(s.personalBest)
                                                .font(RecallType.labelSmall)
                                        }
                                        .foregroundStyle(palette.onLimeContainer)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 4)
                                        .background(palette.lime)
                                        .clipShape(Capsule())
                                    }
                                    Text(headline(pct: pct, wrong: wrong, isRtl: isRtl))
                                        .font(RecallType.titleLarge)
                                        .foregroundStyle(Color.white)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }

                            HStack(spacing: 8) {
                                heroStatPill(formatDuration(session.elapsedSeconds), s.timeLabel)
                                heroStatPill("\(session.items.count)", s.answeredLabel)
                                heroStatPill("\(wrong)", s.missedLabel)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text(s.byQuestionType)
                            .font(RecallType.labelSmall)
                            .foregroundStyle(palette.muted)
                        if !mcItems.isEmpty {
                            typeBar(s.multipleChoice, earned: mcCorrect, total: mcItems.count, color: palette.primary)
                        }
                        if !tfItems.isEmpty {
                            typeBar(s.trueFalse, earned: tfCorrect, total: tfItems.count, color: palette.lime)
                        }
                        if mcItems.isEmpty && tfItems.isEmpty {
                            Text(
                                isRtl
                                    ? "لا توجد أسئلة بدرجات في هذه الجلسة."
                                    : "No gradable questions in this session."
                            )
                            .font(RecallType.bodyMedium)
                            .foregroundStyle(palette.muted)
                        }
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(palette.outline, lineWidth: 1)
                    )

                    if !missed.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(missed.prefix(6)) { m in
                                Text(isRtl ? "س\(m.source.index) خطأ" : "Q\(m.source.index) missed")
                                    .font(RecallType.labelSmall)
                                    .foregroundStyle(palette.onCoralContainer)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(palette.coralContainer)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                .padding(.vertical, 12)
            }

            VStack(spacing: 10) {
                if !missed.isEmpty {
                    Button {
                        store.push(.quizMissed)
                    } label: {
                        Text(s.reviewMissedBtn(missed.count))
                            .font(RecallType.titleMedium)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(Color.white)
                            .background(palette.primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())

                    Button {
                        store.startQuiz(onlyMissed: true)
                    } label: {
                        Text(s.retryMissedBtn(missed.count))
                            .font(RecallType.titleMedium)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(palette.ink)
                            .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                    }
                    .buttonStyle(RecallPressStyle())
                } else {
                    Button {
                        store.startQuiz()
                    } label: {
                        Text(s.practiceAgain)
                            .font(RecallType.titleMedium)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(Color.white)
                            .background(palette.primary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())

                    Button {
                        store.popToRoot()
                    } label: {
                        Text(s.backToExam)
                            .font(RecallType.titleMedium)
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(palette.ink)
                            .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                    }
                    .buttonStyle(RecallPressStyle())
                }
            }
            .padding(.bottom, 12)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .background(palette.background.ignoresSafeArea())
    }

    private func headline(pct: Int, wrong: Int, isRtl: Bool) -> String {
        if isRtl {
            if wrong == 0 { return "أداء مثالي.\nكل الإجابات صحيحة." }
            if pct >= 80 { return "أداء جيد.\nبقي \(wrong) لإصلاحها." }
            if pct >= 50 { return "تقدّم رائع.\n\(wrong) للمراجعة." }
            return "واصل التدريب.\n\(wrong) أخطاء اليوم."
        }
        if wrong == 0 { return "Flawless run.\nEvery answer nailed." }
        if pct >= 80 { return "Nice run.\n\(wrong) left to fix." }
        if pct >= 50 { return "Solid progress.\n\(wrong) to review." }
        return "Keep drilling.\n\(wrong) missed today."
    }

    private func heroStatPill(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value)
                .font(RecallType.titleMedium)
                .foregroundStyle(Color.white)
            Text(label)
                .font(RecallType.labelSmall)
                .foregroundStyle(Color.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.16))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func typeBar(_ label: String, earned: Int, total: Int, color: Color) -> some View {
        let fraction = total > 0 ? CGFloat(earned) / CGFloat(total) : 0
        return VStack(spacing: 6) {
            HStack {
                Text(label)
                    .font(RecallType.bodyMedium)
                    .foregroundStyle(palette.ink)
                Spacer()
                Text("\(earned) / \(total)")
                    .font(RecallType.labelMedium)
                    .foregroundStyle(palette.muted)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.subtle)
                    Capsule().fill(color).frame(width: geo.size.width * min(max(fraction, 0), 1))
                }
            }
            .frame(height: 8)
        }
    }
}

// MARK: - Missed review

struct QuizMissedView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var filter = "all"
    @State private var searchVisible = false
    @State private var searchQuery = ""
    @State private var expandedWhy: Set<Int> = []

    private func isTF(_ item: QuizQuestionItem) -> Bool {
        let choices = item.displayChoices
        guard choices.count == 2 else { return false }
        let lower = choices.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        return lower.contains { $0 == "true" || $0 == "صح" || $0 == "yes" }
            && lower.contains { $0 == "false" || $0 == "خطأ" || $0 == "no" }
    }

    var body: some View {
        let s = store.strings
        let isRtl = s.isRtl
        let allMissed = store.quizState.items.filter { $0.isGradable && $0.isCorrect == false }
        let mcCount = allMissed.filter { !isTF($0) }.count
        let tfCount = allMissed.filter { isTF($0) }.count
        let filtered = allMissed.filter { item in
            let matchesType = filter == "mc" ? !isTF(item) : (filter == "tf" ? isTF(item) : true)
            let matchesQuery = searchQuery.isEmpty
                || item.source.question.localizedCaseInsensitiveContains(searchQuery)
                || item.source.answers.contains { $0.localizedCaseInsensitiveContains(searchQuery) }
            return matchesType && matchesQuery
        }

        VStack(spacing: 0) {
            HStack {
                RecallCircleBackButton { store.pop() }
                Spacer()
                Text(s.missedTitle(allMissed.count))
                    .font(RecallType.titleMedium)
                    .foregroundStyle(palette.ink)
                Spacer()
                Button {
                    searchVisible.toggle()
                } label: {
                    Image(systemName: searchVisible ? "xmark" : "magnifyingglass")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(palette.ink)
                        .frame(width: 48, height: 48)
                        .background(palette.subtle)
                        .clipShape(Circle())
                }
                .buttonStyle(RecallPressStyle(pressedScale: 0.92))
            }

            if searchVisible {
                TextField(isRtl ? "ابحث في الأخطاء…" : "Search missed questions…", text: $searchQuery)
                    .font(RecallType.bodyMedium)
                    .padding(12)
                    .background(palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(palette.outline, lineWidth: 1)
                    )
                    .padding(.top, 10)
            }

            Spacer().frame(height: 10)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip(s.allFilter(allMissed.count), selected: filter == "all", bg: palette.violetSoft, fg: palette.onVioletSoft) {
                        filter = "all"
                    }
                    if mcCount > 0 {
                        chip("\(s.multipleChoice) \(mcCount)", selected: filter == "mc", bg: palette.violetSoft, fg: palette.onVioletSoft) {
                            filter = "mc"
                        }
                    }
                    if tfCount > 0 {
                        chip("\(s.trueFalse) \(tfCount)", selected: filter == "tf", bg: palette.limeContainer, fg: palette.onLimeContainer) {
                            filter = "tf"
                        }
                    }
                }
            }

            ScrollView {
                VStack(spacing: 12) {
                    ForEach(filtered) { item in
                        missedCard(item, s: s, isRtl: isRtl)
                    }
                }
                .padding(.vertical, 12)
            }

            if !allMissed.isEmpty {
                Button {
                    store.startQuiz(onlyMissed: true)
                } label: {
                    HStack(spacing: 6) {
                        Text(s.practiceThese(allMissed.count))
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
                .padding(.bottom, 12)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: 680)
        .frame(maxWidth: .infinity)
        .background(palette.background.ignoresSafeArea())
    }

    private func chip(_ label: String, selected: Bool, bg: Color, fg: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(RecallType.labelLarge)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .foregroundStyle(selected ? fg : palette.ink)
                .background(selected ? bg : palette.surface)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(selected ? Color.clear : palette.outline, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private func missedCard(_ item: QuizQuestionItem, s: RecallStrings, isRtl: Bool) -> some View {
        let tf = isTF(item)
        let userAnswer: String = {
            if !item.userSelections.isEmpty { return item.userSelections.joined(separator: ", ") }
            if !item.userTextAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return item.userTextAnswer }
            return "Skipped"
        }()
        let correctAnswer = item.source.answers.joined(separator: ", ")
        let isWhyOpen = expandedWhy.contains(item.source.index)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 8) {
                    Text("Q\(item.source.index)")
                        .font(RecallType.labelMedium)
                        .foregroundStyle(palette.muted)
                    Text(tf ? s.trueFalse : s.multipleChoice)
                        .font(RecallType.labelSmall)
                        .foregroundStyle(tf ? palette.onLimeContainer : palette.onVioletSoft)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(tf ? palette.limeContainer : palette.violetSoft)
                        .clipShape(Capsule())
                }
                Spacer()
                Button {
                    if isWhyOpen { expandedWhy.remove(item.source.index) }
                    else { expandedWhy.insert(item.source.index) }
                } label: {
                    Text(s.whyQuestion)
                        .font(RecallType.labelLarge)
                        .foregroundStyle(palette.primary)
                }
                .buttonStyle(.plain)
            }

            BidiText(
                text: item.source.question,
                font: RecallType.bodyLarge,
                color: palette.ink
            )

            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.youBox)
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.onCoralContainer)
                    BidiText(
                        text: userAnswer,
                        font: RecallType.bodyMedium,
                        color: palette.onCoralContainer
                    )
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.coralContainer)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(s.correctBadge)
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.onLimeContainer)
                    BidiText(
                        text: correctAnswer,
                        font: RecallType.bodyMedium,
                        color: palette.onLimeContainer
                    )
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.limeContainer)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }

            if isWhyOpen {
                BidiText(
                    text: (item.source.feedback?.isEmpty == false ? item.source.feedback! :
                        (isRtl ? "الإجابة المحفوظة هي: \(correctAnswer)." : "The saved answer key lists: \(correctAnswer).")),
                    font: RecallType.bodySmall,
                    color: palette.muted
                )
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.subtle)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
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
}
