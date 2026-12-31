import SwiftUI

struct ProgressViewScreen: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    private var attempts: [QuizAttemptEntity] { store.store.attempts }
    private var exams: [FormExportEntity] { store.store.exams }

    private var avgScore: Int {
        guard !attempts.isEmpty else { return 0 }
        return Int((Double(attempts.reduce(0) { $0 + $1.scorePct }) / Double(attempts.count)).rounded())
    }

    var body: some View {
        let s = store.strings
        let isRtl = s.isRtl
        let totalCorrect = attempts.reduce(0) { $0 + $1.correctCount }
        let totalMissed = attempts.reduce(0) { $0 + $1.wrongCount }
        let totalQuestionsSaved = exams.reduce(0) { $0 + $1.totalQuestions }

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.progressTitle)
                        .font(RecallType.displaySmall)
                        .foregroundStyle(palette.ink)
                    Text(s.progressSubtitle)
                        .font(RecallType.bodyMedium)
                        .foregroundStyle(palette.muted)
                }
                .padding(.top, 4)

                RecallHeroCard {
                    HStack(spacing: 18) {
                        RecallScoreRing(
                            percentage: avgScore,
                            subtitle: attempts.isEmpty
                                ? (isRtl ? "لا محاولات" : "no runs")
                                : (isRtl ? "متوسط" : "avg score"),
                            useLimeAccent: true,
                            onDarkSurface: true,
                            size: 108,
                            strokeWidth: 9
                        )

                        VStack(alignment: .leading, spacing: 6) {
                            Text(s.overallAccuracy)
                                .font(RecallType.labelSmall)
                                .foregroundStyle(Color.white.opacity(0.78))
                            Text(headline(isRtl: isRtl))
                                .font(RecallType.titleLarge)
                                .foregroundStyle(Color.white)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(
                                isRtl
                                    ? "\(totalCorrect) صحيح · \(totalMissed) خطأ في \(attempts.count) محاولات"
                                    : "\(totalCorrect) right · \(totalMissed) missed across \(attempts.count) runs"
                            )
                            .font(RecallType.bodySmall)
                            .foregroundStyle(Color.white.opacity(0.85))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                HStack(spacing: 10) {
                    statCard("\(exams.count)", s.examsStat)
                    statCard("\(attempts.count)", s.attemptsStat)
                    statCard("\(totalQuestionsSaved)", s.questionsStat)
                }

                Text(s.recentAttempts)
                    .font(RecallType.titleMedium)
                    .foregroundStyle(palette.ink)
                    .padding(.top, 4)

                if attempts.isEmpty {
                    emptyCard(s, isRtl: isRtl)
                } else {
                    ForEach(attempts) { attempt in
                        Button {
                            if let exam = exams.first(where: { $0.id == attempt.examId }) {
                                store.openExam(exam)
                            }
                        } label: {
                            attemptRow(attempt, isRtl: isRtl)
                        }
                        .buttonStyle(.plain)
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

    private func headline(isRtl: Bool) -> String {
        if attempts.isEmpty {
            return isRtl ? "جاهز لأول محاولة" : "Ready for your first run"
        }
        if avgScore >= 85 { return isRtl ? "أداء ممتاز بلا إنترنت" : "Crushing it offline" }
        if avgScore >= 65 { return isRtl ? "تقدّم قوي وثابت" : "Building solid mastery" }
        return isRtl ? "واصل مراجعة الأخطاء" : "Keep reviewing missed"
    }

    private func statCard(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(RecallType.headlineSmall)
                .foregroundStyle(palette.ink)
            Text(label)
                .font(RecallType.bodySmall)
                .foregroundStyle(palette.muted)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }

    private func emptyCard(_ s: RecallStrings, isRtl: Bool) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 24, weight: .regular))
                .foregroundStyle(palette.onVioletSoft)
                .frame(width: 56, height: 56)
                .background(palette.violetSoft)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            Text(s.noRunsYet)
                .font(RecallType.titleMedium)
                .foregroundStyle(palette.ink)
            Text(
                isRtl
                    ? "أكمل اختباراً بلا إنترنت لتتبع نتائجك ونقاط ضعفك هنا."
                    : "Finish an offline practice quiz to track scores and weak spots here."
            )
            .font(RecallType.bodySmall)
            .foregroundStyle(palette.muted)
            .multilineTextAlignment(.center)
            Button {
                store.switchTab(.library)
            } label: {
                Text(s.goToLibrary)
                    .font(RecallType.titleMedium)
                    .padding(.horizontal, 20)
                    .frame(height: 46)
                    .foregroundStyle(Color.white)
                    .background(palette.primary)
                    .clipShape(Capsule())
            }
            .buttonStyle(RecallPressStyle())
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }

    private func attemptRow(_ attempt: QuizAttemptEntity, isRtl: Bool) -> some View {
        let barColor: Color = attempt.scorePct >= 75 ? palette.lime : (attempt.scorePct >= 50 ? palette.primary : palette.coral)
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: isRtl ? "ar" : "en_US")
        fmt.dateFormat = "d MMM · HH:mm"
        let dateText = fmt.string(from: Date(timeIntervalSince1970: Double(attempt.timestampEpochMs) / 1000))

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 1) {
                    BidiText(
                        text: attempt.examTitle,
                        font: RecallType.titleSmall,
                        color: palette.ink,
                        lineLimit: 1
                    )
                    Text(
                        isRtl
                            ? "\(attempt.correctCount)/\(attempt.totalGradable) صحيح · \(dateText)"
                            : "\(attempt.correctCount)/\(attempt.totalGradable) right · \(dateText)"
                    )
                    .font(RecallType.bodySmall)
                    .foregroundStyle(palette.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text("\(attempt.scorePct)%")
                    .font(RecallType.titleMedium)
                    .foregroundStyle(attempt.scorePct >= 75 ? palette.onLimeContainer : palette.onCoralContainer)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.subtle)
                    Capsule()
                        .fill(barColor)
                        .frame(width: geo.size.width * CGFloat(min(max(attempt.scorePct, 0), 100)) / 100)
                }
            }
            .frame(height: 7)
        }
        .padding(16)
        .background(palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }
}
