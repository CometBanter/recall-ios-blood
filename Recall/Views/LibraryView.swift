import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    private var dateLabel: String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: store.strings.isRtl ? "ar" : "en_US")
        fmt.dateFormat = "EEEE · d MMM"
        return fmt.string(from: Date()).uppercased()
    }

    private var sortedExams: [FormExportEntity] {
        let exams = store.store.exams
        switch store.librarySort {
        case .name: return exams.sorted { $0.title.lowercased() < $1.title.lowercased() }
        case .score: return exams.sorted { ($0.bestScorePct ?? -1) > ($1.bestScorePct ?? -1) }
        case .recent:
            return exams.sorted {
                let a = $0.lastAttemptEpochMs ?? $0.extractedAtEpochMs
                let b = $1.lastAttemptEpochMs ?? $1.extractedAtEpochMs
                return a > b
            }
        }
    }

    private var heroExam: FormExportEntity? {
        store.store.exams.first { $0.lastResumeIndex > 0 } ?? store.store.exams.first
    }

    private var sortLabel: String {
        let s = store.strings
        switch store.librarySort {
        case .name: return s.sortName
        case .score: return s.sortScore
        case .recent: return s.sortRecent
        }
    }

    var body: some View {
        let s = store.strings
        let exams = sortedExams

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                header(s)

                if let hero = heroExam {
                    heroCard(hero, s: s)
                } else {
                    emptyHero(s)
                }

                if !exams.isEmpty {
                    sectionHeader(s, count: exams.count)
                    ForEach(exams) { exam in
                        Button {
                            store.openExam(exam)
                        } label: {
                            examCard(exam, s: s)
                        }
                        .buttonStyle(RecallPressStyle())
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 108)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
    }

    // MARK: - Header

    private func header(_ s: RecallStrings) -> some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(dateLabel)
                    .font(RecallType.labelSmall)
                    .foregroundStyle(palette.muted)
                Text(s.yourExams)
                    .font(RecallType.displaySmall)
                    .foregroundStyle(palette.ink)
            }
            Spacer()
            Text("R")
                .font(RecallType.titleMedium)
                .foregroundStyle(palette.background)
                .frame(width: 44, height: 44)
                .background(palette.ink)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .padding(.top, 4)
    }

    // MARK: - Hero

    private func heroCard(_ hero: FormExportEntity, s: RecallStrings) -> some View {
        let missedCount = hero.missedIndices.count
        let total = max(hero.totalQuestions, 1)
        let resumeQ = min(hero.lastResumeIndex + 1, total)
        let pct: Int
        if hero.lastResumeIndex > 0 && hero.totalQuestions > 0 {
            pct = Int((Double(hero.lastResumeIndex) / Double(hero.totalQuestions)) * 100)
        } else if let best = hero.bestScorePct {
            pct = best
        } else if hero.totalQuestions > 0 {
            pct = Int((Double(hero.answersFound) / Double(hero.totalQuestions)) * 100)
        } else {
            pct = 0
        }
        let readyLabel = s.isRtl ? "جاهز للتدريب" : "READY TO PRACTICE"

        return RecallHeroCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(hero.lastResumeIndex > 0 ? s.continueWhereLeftOff : readyLabel)
                            .font(RecallType.labelSmall)
                            .foregroundStyle(Color.white.opacity(0.8))
                        BidiText(
                            text: hero.title,
                            font: RecallType.headlineMedium,
                            color: .white,
                            lineLimit: 2
                        )
                        Text(heroSubtitle(hero, s: s, resumeQ: resumeQ, missedCount: missedCount))
                            .font(RecallType.bodySmall)
                            .foregroundStyle(Color.white.opacity(0.85))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.trailing, 12)

                    RecallScoreRing(
                        percentage: pct,
                        useLimeAccent: true,
                        onDarkSurface: true,
                        size: 78,
                        strokeWidth: 7
                    )
                }

                HStack(spacing: 10) {
                    Button {
                        store.openExam(hero)
                        store.startQuiz(resumeIndex: hero.lastResumeIndex)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 15, weight: .regular))
                            Text(hero.lastResumeIndex > 0 ? s.resume : s.startQuiz)
                                .font(RecallType.titleMedium)
                        }
                        .padding(.horizontal, 20)
                        .frame(height: 48)
                        .foregroundStyle(palette.primary)
                        .background(Color.white)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())

                    if missedCount > 0 {
                        Button {
                            store.openExam(hero)
                            store.startQuiz(onlyMissed: true)
                        } label: {
                            Text(s.missedOnly)
                                .font(RecallType.labelLarge)
                                .padding(.horizontal, 18)
                                .frame(height: 48)
                                .foregroundStyle(Color.white)
                                .background(Color.white.opacity(0.22))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(RecallPressStyle())
                    }
                }
            }
        }
    }

    private func heroSubtitle(_ hero: FormExportEntity, s: RecallStrings, resumeQ: Int, missedCount: Int) -> String {
        if hero.lastResumeIndex > 0 {
            return s.isRtl
                ? "السؤال \(resumeQ) من \(hero.totalQuestions) · \(missedCount) أخطاء حتى الآن"
                : "Question \(resumeQ) of \(hero.totalQuestions) · \(missedCount) missed so far"
        }
        let tail: String
        if missedCount > 0 {
            tail = s.isRtl ? "\(missedCount) للمراجعة" : "\(missedCount) to retry"
        } else {
            tail = s.isRtl ? "يعمل بلا إنترنت" : "works offline"
        }
        return "\(hero.answersFound)/\(hero.totalQuestions) \(s.isRtl ? "إجابة محفوظة" : "keys saved") · \(tail)"
    }

    private func emptyHero(_ s: RecallStrings) -> some View {
        RecallHeroCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(s.isRtl ? "خزنتك بلا إنترنت" : "YOUR OFFLINE VAULT")
                    .font(RecallType.labelSmall)
                    .foregroundStyle(Color.white.opacity(0.8))
                Text(s.noExamsTitle)
                    .font(RecallType.headlineMedium)
                    .foregroundStyle(Color.white)
                Text(s.noExamsBody)
                    .font(RecallType.bodyMedium)
                    .foregroundStyle(Color.white.opacity(0.86))
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    store.switchTab(.importTab)
                } label: {
                    Text(s.addFirstExam)
                        .font(RecallType.titleMedium)
                        .padding(.horizontal, 20)
                        .frame(height: 48)
                        .foregroundStyle(palette.primary)
                        .background(Color.white)
                        .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())
                .padding(.top, 4)
            }
        }
    }

    // MARK: - Section header

    private func sectionHeader(_ s: RecallStrings, count: Int) -> some View {
        HStack {
            Text("\(s.allExams) · \(count)")
                .font(RecallType.titleMedium)
                .foregroundStyle(palette.ink)
            Spacer()
            Button {
                cycleSort()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 14, weight: .regular))
                    Text(sortLabel)
                        .font(RecallType.labelLarge)
                }
                .foregroundStyle(palette.muted)
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 4)
    }

    private func cycleSort() {
        switch store.librarySort {
        case .recent: store.librarySort = .name
        case .name: store.librarySort = .score
        case .score: store.librarySort = .recent
        }
        RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
    }

    // MARK: - Exam card

    private func examCard(_ exam: FormExportEntity, s: RecallStrings) -> some View {
        let missing = max(0, exam.totalQuestions - exam.answersFound)
        let missedCount = exam.missedIndices.count

        return HStack(spacing: 12) {
            RecallCategoryIcon(title: exam.title, size: 48)

            VStack(alignment: .leading, spacing: 3) {
                BidiText(
                    text: exam.title,
                    font: RecallType.titleMedium,
                    color: palette.ink,
                    lineLimit: 1
                )
                Text(subtitle(exam, s: s, missing: missing, missedCount: missedCount))
                    .font(RecallType.bodySmall)
                    .foregroundStyle(missing > 0 ? palette.onCoralContainer : palette.muted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let best = exam.bestScorePct {
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(best)%")
                        .font(RecallType.titleSmall)
                        .foregroundStyle(best >= 70 ? palette.onLimeContainer : palette.onCoralContainer)
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(palette.subtle)
                            .frame(width: 58, height: 6)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(best >= 70 ? palette.lime : palette.coral)
                            .frame(width: 58 * CGFloat(min(max(best, 0), 100)) / 100, height: 6)
                    }
                    .frame(width: 58, height: 6)
                }
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(palette.muted)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }

    private func subtitle(_ exam: FormExportEntity, s: RecallStrings, missing: Int, missedCount: Int) -> String {
        if missing > 0 {
            return "\(s.questionsCount(exam.totalQuestions)) · \(s.missingAnswers(missing))"
        }
        if missedCount > 0 {
            return "\(s.questionsCount(exam.totalQuestions)) · \(s.toReview(missedCount))"
        }
        if exam.attemptCount == 0 {
            return "\(s.questionsCount(exam.totalQuestions)) · \(s.noAttemptsYet)"
        }
        if s.isRtl {
            return "\(s.questionsCount(exam.totalQuestions)) · \(exam.attemptCount) محاولات"
        }
        return "\(s.questionsCount(exam.totalQuestions)) · \(exam.attemptCount) attempt\(exam.attemptCount == 1 ? "" : "s")"
    }
}
