import SwiftUI

struct ReviewAnswersView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var editingQuestion: ExtractedQuestionJson? = nil

    var body: some View {
        guard let result = store.activeResult else { return AnyView(EmptyView()) }
        let s = store.strings
        let isRtl = s.isRtl
        let payload = result.payload
        let learned = payload.answersFound
        let needYou = max(0, payload.totalQuestions - learned)

        return AnyView(
            VStack(spacing: 0) {
                HStack {
                    RecallCircleBackButton { store.pop() }
                    Spacer()
                    Text(s.review)
                        .font(RecallType.titleSmall)
                        .foregroundStyle(palette.muted)
                    Spacer()
                    Spacer().frame(width: 48)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(s.checkTheAnswers)
                                .font(RecallType.displaySmall)
                                .foregroundStyle(palette.ink)
                            HStack(spacing: 8) {
                                HStack(spacing: 4) {
                                    Image(systemName: "bolt.fill")
                                        .font(.system(size: 13, weight: .regular))
                                    Text(isRtl ? "\(learned) متعلّمة" : "\(learned) learned")
                                        .font(RecallType.labelMedium)
                                }
                                .foregroundStyle(palette.onLimeContainer)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(palette.limeContainer)
                                .clipShape(Capsule())

                                if needYou > 0 {
                                    HStack(spacing: 4) {
                                        Image(systemName: "questionmark.circle")
                                            .font(.system(size: 13, weight: .regular))
                                        Text(isRtl ? "\(needYou) تحتاجك" : "\(needYou) need you")
                                            .font(RecallType.labelMedium)
                                    }
                                    .foregroundStyle(palette.onCoralContainer)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(palette.coralContainer)
                                    .clipShape(Capsule())
                                }
                            }
                        }

                        VStack(spacing: 0) {
                            ForEach(Array(payload.questions.enumerated()), id: \.element.id) { idx, q in
                                Button {
                                    editingQuestion = q
                                } label: {
                                    HStack(spacing: 10) {
                                        Text(String(format: "%02d", q.index))
                                            .font(RecallType.labelMedium)
                                            .foregroundStyle(palette.muted)
                                        BidiText(
                                            text: q.question,
                                            font: RecallType.bodyMedium,
                                            color: palette.ink,
                                            lineLimit: 1
                                        )
                                        let hasAnswer = !q.answers.isEmpty
                                        Text(
                                            hasAnswer
                                                ? String(q.answers.joined(separator: ", ").prefix(14))
                                                : s.setAnswer
                                        )
                                        .font(RecallType.labelSmall)
                                        .foregroundStyle(hasAnswer ? palette.onLimeContainer : palette.onCoralContainer)
                                        .lineLimit(1)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 5)
                                        .background(hasAnswer ? palette.limeContainer : palette.coralContainer)
                                        .clipShape(Capsule())
                                    }
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 14)
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                if idx < payload.questions.count - 1 {
                                    Rectangle()
                                        .fill(palette.outline)
                                        .frame(height: 1)
                                }
                            }
                        }
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )
                    }
                    .padding(.vertical, 12)
                }

                VStack(spacing: 8) {
                    Button {
                        store.saveStructureOnlyAndReview()
                        store.popToRoot()
                    } label: {
                        HStack(spacing: 6) {
                            Text(s.saveExam)
                                .font(RecallType.titleMedium)
                            Image(systemName: "checkmark")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(Color.white)
                        .background(palette.primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())

                    if needYou > 0 {
                        Text(
                            isRtl
                                ? "\(needYou) أسئلة تبقى متخطّاة حتى تحدّد إجابتها."
                                : "\(needYou) question\(needYou == 1 ? "" : "s") stay skipped until you set them."
                        )
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.muted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .background(palette.background.ignoresSafeArea())
            .sheet(item: $editingQuestion) { q in
                ManualAnswerSheet(question: q) { newAnswers in
                    store.updateManualAnswer(questionIndex: q.index, newAnswers: newAnswers)
                }
            }
        )
    }
}
