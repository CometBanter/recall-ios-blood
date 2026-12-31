import SwiftUI

struct ExamDetailView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showDeleteConfirm = false
    @State private var shareURL: URL? = nil

    private var entity: FormExportEntity? { store.activeExamEntity }

    private var attempts: [QuizAttemptEntity] {
        guard let id = store.editingExamId else { return [] }
        return store.store.attempts.filter { $0.examId == id }
    }

    private var dateFmt: DateFormatter {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: store.strings.isRtl ? "ar" : "en_US")
        fmt.dateFormat = "MMM d"
        return fmt
    }

    var body: some View {
        guard let result = store.activeResult else {
            return AnyView(EmptyView())
        }
        let s = store.strings
        let isRtl = s.isRtl
        let payload = result.payload
        let typeCount = Set(payload.questions.map { $0.type }).count
        let missedCount = entity?.missedIndices.count ?? 0
        let manualCount = payload.questions.filter { $0.answerSource == "manual" }.count
        let learnedCount = max(0, payload.answersFound - manualCount)

        return AnyView(
            VStack(spacing: 0) {
                HStack {
                    RecallCircleBackButton { store.popToRoot() }
                    Spacer()
                    Button {
                        if let url = store.exportJsonUrl(for: result) { shareURL = url }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .regular))
                            .foregroundStyle(palette.ink)
                            .frame(width: 48, height: 48)
                            .background(palette.subtle)
                            .clipShape(Circle())
                    }
                    .buttonStyle(RecallPressStyle(pressedScale: 0.92))
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        RecallHeroCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(isRtl ? "امتحان بلا إنترنت" : "OFFLINE EXAM")
                                    .font(RecallType.labelSmall)
                                    .foregroundStyle(Color.white.opacity(0.8))
                                BidiText(
                                    text: payload.title,
                                    font: RecallType.displaySmall,
                                    color: .white
                                )
                                HStack(spacing: 8) {
                                    translucentPill(s.questionsCount(payload.totalQuestions))
                                    translucentPill(
                                        isRtl ? "\(typeCount) أنواع"
                                             : "\(typeCount) type\(typeCount == 1 ? "" : "s")"
                                    )
                                    HStack(spacing: 4) {
                                        Image(systemName: "wifi.slash")
                                            .font(.system(size: 11, weight: .bold))
                                        Text(isRtl ? "بلا إنترنت" : "Offline")
                                            .font(RecallType.labelSmall)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .foregroundStyle(Color(hex: 0x1F3005))
                                    .background(palette.lime)
                                    .clipShape(Capsule())
                                }
                            }
                        }

                        HStack(spacing: 10) {
                            statTile(
                                entity?.bestScorePct.map { "\($0)%" } ?? "—",
                                label: s.bestScore,
                                bg: palette.surface,
                                fg: palette.ink
                            )
                            statTile(
                                entity?.lastAttemptEpochMs.map { dateFmt.string(from: Date(timeIntervalSince1970: Double($0) / 1000)) }
                                    ?? (isRtl ? "جديد" : "New"),
                                label: s.lastAttempt,
                                bg: palette.surface,
                                fg: palette.ink
                            )
                            statTile(
                                "\(missedCount)",
                                label: s.stillMissed,
                                bg: missedCount > 0 ? palette.coralContainer : palette.surface,
                                fg: missedCount > 0 ? palette.onCoralContainer : palette.ink
                            )
                        }

                        Button {
                            store.push(.reviewAnswers)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 15, weight: .regular))
                                    .foregroundStyle(palette.onLimeContainer)
                                Text(
                                    isRtl
                                        ? "الإجابات: \(learnedCount) متعلّمة · \(manualCount) منك"
                                        : "Answers: \(learnedCount) learned · \(manualCount) set by you"
                                )
                                .font(RecallType.bodyMedium)
                                .foregroundStyle(palette.ink)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .regular))
                                    .foregroundStyle(palette.muted)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 14)
                            .background(palette.subtle)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        VStack(alignment: .leading, spacing: 12) {
                            Text(s.recentAttempts.uppercased())
                                .font(RecallType.labelSmall)
                                .foregroundStyle(palette.muted)
                            if attempts.isEmpty {
                                Text(
                                    isRtl
                                        ? "لا توجد محاولات بعد — ابدأ أول اختبار بلا إنترنت بالأسفل."
                                        : "No attempts yet — start your first offline run below."
                                )
                                .font(RecallType.bodySmall)
                                .foregroundStyle(palette.muted)
                            } else {
                                ForEach(attempts.prefix(4)) { att in
                                    HStack(spacing: 10) {
                                        Text("\(att.scorePct)%")
                                            .font(RecallType.titleSmall)
                                            .foregroundStyle(palette.ink)
                                            .frame(width: 42, alignment: .leading)
                                        GeometryReader { geo in
                                            ZStack(alignment: .leading) {
                                                RoundedRectangle(cornerRadius: 4).fill(palette.subtle)
                                                RoundedRectangle(cornerRadius: 4)
                                                    .fill(att.scorePct >= 70 ? palette.lime : palette.coral)
                                                    .frame(width: geo.size.width * CGFloat(min(max(att.scorePct, 0), 100)) / 100)
                                            }
                                        }
                                        .frame(height: 8)
                                        Text(dateFmt.string(from: Date(timeIntervalSince1970: Double(att.timestampEpochMs) / 1000)))
                                            .font(RecallType.labelSmall)
                                            .foregroundStyle(palette.muted)
                                    }
                                }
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
                    .padding(.vertical, 12)
                }

                VStack(spacing: 10) {
                    Button {
                        store.startQuiz()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                                .font(.system(size: 17, weight: .regular))
                            Text(s.startQuiz)
                                .font(RecallType.titleMedium)
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(Color.white)
                        .background(palette.primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())

                    Button {
                        if let url = store.exportHtmlUrl(for: result) { shareURL = url }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left.forwardslash.chevron.right")
                                .font(.system(size: 16, weight: .regular))
                            Text(isRtl ? "تصدير HTML" : "Export HTML")
                                .font(RecallType.titleSmall)
                        }
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .foregroundStyle(palette.ink)
                        .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                    }
                    .buttonStyle(RecallPressStyle())

                    if missedCount > 0 {
                        Button {
                            store.startQuiz(onlyMissed: true)
                        } label: {
                            Text(s.practiceMissedBtn(missedCount))
                                .font(RecallType.titleSmall)
                                .frame(maxWidth: .infinity, minHeight: 50)
                                .foregroundStyle(palette.ink)
                                .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                        }
                        .buttonStyle(RecallPressStyle())
                    }

                    HStack {
                        footerAction("curlybraces", "JSON") { store.push(.jsonInspector) }
                        footerAction("arrow.down.circle", s.exportBtn) {
                            if let url = store.exportJsonUrl(for: result) { shareURL = url }
                        }
                        footerAction("trash", s.deleteBtn) { showDeleteConfirm = true }
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(.bottom, 10)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .background(palette.background.ignoresSafeArea())
            .alert(isRtl ? "حذف الامتحان؟" : "Delete exam?", isPresented: $showDeleteConfirm) {
                Button(s.cancel, role: .cancel) {}
                Button(s.deleteBtn, role: .destructive) {
                    if let id = store.editingExamId { store.deleteExam(id) }
                    store.popToRoot()
                }
            } message: {
                Text(
                    isRtl
                        ? "سيتم حذف \"\(payload.title)\" وسجل محاولاته من هذا الجهاز."
                        : "This removes \"\(payload.title)\" and its local attempt history from this phone."
                )
            }
            .sheet(item: Binding(
                get: { shareURL.map(ShareItem.init) },
                set: { if $0 == nil { shareURL = nil } }
            )) { item in
                ShareSheet(items: [item.url])
            }
        )
    }

    private func translucentPill(_ text: String) -> some View {
        Text(text)
            .font(RecallType.labelSmall)
            .foregroundStyle(Color.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.white.opacity(0.2))
            .clipShape(Capsule())
    }

    private func statTile(_ value: String, label: String, bg: Color, fg: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(RecallType.headlineSmall)
                .foregroundStyle(fg)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(RecallType.labelSmall)
                .foregroundStyle(fg.opacity(0.72))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(bg)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
    }

    private func footerAction(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .regular))
                Text(label)
                    .font(RecallType.labelMedium)
            }
            .foregroundStyle(palette.muted)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .buttonStyle(.plain)
    }
}
