import SwiftUI
import UniformTypeIdentifiers

struct ImportHubView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showFileImporter = false

    var body: some View {
        let s = store.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.addAnExam)
                        .font(.largeTitle.weight(.black))
                        .foregroundStyle(palette.ink)
                    Text(s.addAnExamSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(palette.muted)
                }

                Button {
                    store.startGoogleFormImport()
                } label: {
                    RecallHeroCard {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(.white.opacity(0.18))
                                    .frame(width: 52, height: 52)
                                Image(systemName: "link.badge.plus")
                                    .font(.title2.weight(.bold))
                                    .foregroundStyle(RecallColors.acidLime)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(s.fromGoogleForm)
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(.white)
                                Text(s.fromGoogleFormSub)
                                    .font(.caption)
                                    .foregroundStyle(.white.opacity(0.85))
                            }
                            Spacer()
                            Image(systemName: "arrow.forward.circle.fill")
                                .font(.title2)
                                .foregroundStyle(RecallColors.acidLime)
                        }
                    }
                }
                .buttonStyle(.plain)

                HStack {
                    Text(s.noLinkBackup)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(palette.ink)
                    Spacer()
                    RecallStatusPill(text: s.backupChip, background: palette.subtle, foreground: palette.muted)
                }
                .padding(.top, 4)

                optionRow(
                    title: s.pasteQuestions,
                    subtitle: s.pasteQuestionsSub,
                    icon: "doc.on.clipboard.fill",
                    badge: s.fastestChip,
                    badgeBg: palette.limeContainer,
                    badgeFg: palette.onLimeContainer
                ) {
                    store.push(.pasteBlocks)
                }

                optionRow(
                    title: s.copyAiPrompt,
                    subtitle: s.copyAiPromptSub,
                    icon: "sparkles",
                    badge: nil,
                    badgeBg: palette.violetSoft,
                    badgeFg: palette.onVioletSoft
                ) {
                    store.copyAiPrompt()
                }

                optionRow(
                    title: s.writeByHand,
                    subtitle: s.writeByHandSub,
                    icon: "square.and.pencil",
                    badge: nil,
                    badgeBg: palette.subtle,
                    badgeFg: palette.muted
                ) {
                    store.editingExamId = nil
                    store.activeResult = nil
                    store.push(.newQuestion)
                }

                Button {
                    showFileImporter = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "folder.fill")
                        Text(s.openJsonFile)
                    }
                }
                .buttonStyle(RecallSecondaryButtonStyle())
                .padding(.top, 4)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 108)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [.json, .plainText],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                store.importJsonFile(url: url)
            }
        }
    }

    private func optionRow(
        title: String,
        subtitle: String,
        icon: String,
        badge: String?,
        badgeBg: Color,
        badgeFg: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            RecallCard(padding: 16) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(palette.violetSoft)
                            .frame(width: 46, height: 46)
                        Image(systemName: icon)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundStyle(palette.primary)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text(title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(palette.ink)
                            if let badge {
                                RecallStatusPill(text: badge, background: badgeBg, foreground: badgeFg)
                            }
                        }
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(palette.muted)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
