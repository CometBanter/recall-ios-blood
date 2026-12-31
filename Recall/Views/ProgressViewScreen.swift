import SwiftUI

struct ProgressViewScreen: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.progressTitle)
                        .font(.largeTitle.weight(.black))
                        .foregroundStyle(palette.ink)
                    Text(s.progressSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(palette.muted)
                }

                RecallHeroCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.overallAccuracy)
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(RecallColors.acidLime)
                            .tracking(0.8)
                        Text(store.overallAccuracyPct.map { "\($0)%" } ?? "—")
                            .font(.system(size: 56, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                    }
                }

                HStack(spacing: 10) {
                    statTile(s.examsStat, "\(store.store.exams.count)")
                    statTile(s.attemptsStat, "\(store.store.attempts.count)")
                    statTile(s.questionsStat, "\(store.totalQuestionsCount)")
                }

                if store.store.attempts.isEmpty {
                    RecallCard(padding: 24) {
                        VStack(spacing: 12) {
                            Image(systemName: "chart.bar.xaxis")
                                .font(.largeTitle)
                                .foregroundStyle(palette.muted)
                            Text(s.noRunsYet)
                                .font(.headline.weight(.bold))
                                .foregroundStyle(palette.ink)
                            Button(s.goToLibrary) {
                                store.switchTab(.library)
                            }
                            .buttonStyle(RecallPrimaryButtonStyle())
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else {
                    Text(s.recentAttempts)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(palette.ink)
                    LazyVStack(spacing: 10) {
                        ForEach(store.store.attempts.prefix(20)) { attempt in
                            RecallCard(padding: 14) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        BidiText(text: attempt.examTitle, font: .subheadline, weight: .bold, color: palette.ink, lineLimit: 1)
                                        Text("\(attempt.correctCount)/\(attempt.totalGradable) · \(attempt.elapsedSeconds)s · \(formatDate(attempt.timestampEpochMs))")
                                            .font(.caption)
                                            .foregroundStyle(palette.muted)
                                    }
                                    Spacer()
                                    RecallStatusPill(
                                        text: "\(attempt.scorePct)%",
                                        background: attempt.scorePct >= 80 ? palette.limeContainer : palette.violetSoft,
                                        foreground: attempt.scorePct >= 80 ? palette.onLimeContainer : palette.onVioletSoft
                                    )
                                }
                            }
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

    private func statTile(_ label: String, _ value: String) -> some View {
        RecallCard(padding: 14) {
            VStack(spacing: 4) {
                Text(value)
                    .font(.title2.weight(.black))
                    .foregroundStyle(palette.ink)
                Text(label)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(palette.muted)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func formatDate(_ epochMs: Int64) -> String {
        let df = DateFormatter()
        df.dateStyle = .short
        df.timeStyle = .short
        return df.string(from: Date(timeIntervalSince1970: Double(epochMs) / 1000.0))
    }
}
