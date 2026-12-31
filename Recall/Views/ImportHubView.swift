import SwiftUI
import UniformTypeIdentifiers

struct ImportHubView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showJsonImporter = false

    var body: some View {
        let s = store.strings

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.addAnExam)
                        .font(RecallType.displaySmall)
                        .foregroundStyle(palette.ink)
                    Text(s.addAnExamSubtitle)
                        .font(RecallType.bodyMedium)
                        .foregroundStyle(palette.muted)
                }
                .padding(.top, 4)

                Button {
                    store.startGoogleFormImport()
                } label: {
                    RecallHeroCard {
                        HStack(spacing: 14) {
                            Image(systemName: "link")
                                .font(.system(size: 24, weight: .regular))
                                .foregroundStyle(Color.white)
                                .frame(width: 50, height: 50)
                                .background(Color.white.opacity(0.22))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(s.fromGoogleForm)
                                    .font(RecallType.titleMedium)
                                    .foregroundStyle(Color.white)
                                Text(s.fromGoogleFormSub)
                                    .font(RecallType.bodySmall)
                                    .foregroundStyle(Color.white.opacity(0.85))
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Color.white)
                        }
                    }
                }
                .buttonStyle(RecallPressStyle())

                HStack(spacing: 8) {
                    Text(s.noLinkBackup)
                        .font(RecallType.titleSmall)
                        .foregroundStyle(palette.ink)
                    Text(s.backupChip)
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.muted)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(palette.subtle)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .padding(.top, 6)

                optionRow(
                    icon: "doc.on.clipboard",
                    iconBg: palette.limeContainer,
                    iconTint: palette.onLimeContainer,
                    title: s.pasteQuestions,
                    subtitle: s.pasteQuestionsSub,
                    badge: s.fastestChip,
                    badgeBg: palette.limeContainer,
                    badgeFg: palette.onLimeContainer
                ) {
                    store.push(.pasteBlocks)
                }

                optionRow(
                    icon: "wand.and.stars",
                    iconBg: palette.skyContainer,
                    iconTint: palette.onSkyContainer,
                    title: s.copyAiPrompt,
                    subtitle: s.copyAiPromptSub
                ) {
                    store.copyAiPrompt()
                }

                optionRow(
                    icon: "square.and.pencil",
                    iconBg: palette.subtle,
                    iconTint: palette.muted,
                    title: s.writeByHand,
                    subtitle: s.writeByHandSub
                ) {
                    store.push(.newQuestion)
                }

                Button {
                    showJsonImporter = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "folder")
                            .font(.system(size: 16, weight: .regular))
                        Text(s.openJsonFile)
                            .font(RecallType.titleSmall)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(palette.muted)
                }
                .buttonStyle(.plain)
                .padding(.top, 16)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 108)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
        .fileImporter(
            isPresented: $showJsonImporter,
            allowedContentTypes: [.json, .plainText],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                store.importJsonFile(url: url)
            }
        }
    }

    private func optionRow(
        icon: String,
        iconBg: Color,
        iconTint: Color,
        title: String,
        subtitle: String,
        badge: String? = nil,
        badgeBg: Color = .clear,
        badgeFg: Color = .clear,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .regular))
                    .foregroundStyle(iconTint)
                    .frame(width: 48, height: 48)
                    .background(iconBg)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(RecallType.titleMedium)
                            .foregroundStyle(palette.ink)
                        if let badge, !badge.isEmpty {
                            Text(badge)
                                .font(RecallType.labelSmall)
                                .foregroundStyle(badgeFg)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(badgeBg)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                    Text(subtitle)
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(palette.muted)
            }
            .padding(14)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )
        }
        .buttonStyle(RecallPressStyle())
    }
}
