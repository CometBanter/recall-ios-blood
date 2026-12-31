import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showClearDialog = false
    @State private var shareURL: URL? = nil

    private var exams: [FormExportEntity] { store.store.exams }

    private var storageText: String {
        let totalBytes = exams.reduce(0) { $0 + $1.formattedJson.utf8.count }
        let sizeStr: String
        if totalBytes >= 1_048_576 {
            sizeStr = String(format: "%.1f MB", Double(totalBytes) / 1_048_576.0)
        } else if totalBytes >= 1024 {
            sizeStr = "\(totalBytes / 1024) KB"
        } else {
            sizeStr = "\(totalBytes) B"
        }
        let examLabel = exams.count == 1 ? "1 exam" : "\(exams.count) exams"
        return "\(examLabel) · \(sizeStr)"
    }

    private var currentLanguageLabel: String {
        switch store.settings.languageCode {
        case "en": return "English"
        case "ar": return "العربية (Arabic · RTL)"
        default: return "Follow phone language"
        }
    }

    var body: some View {
        let s = store.strings

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(s.settingsTitle)
                    .font(RecallType.displaySmall)
                    .foregroundStyle(palette.ink)
                    .padding(.top, 4)

                // Behaviour
                VStack(spacing: 0) {
                    RecallSwitchRow(
                        icon: "iphone.radiowaves.left.and.right",
                        iconBg: palette.violetSoft,
                        iconTint: palette.onVioletSoft,
                        title: s.hapticsTitle,
                        subtitle: s.hapticsSub,
                        isOn: store.settings.hapticsEnabled
                    ) { on in
                        store.updateSettings { $0.hapticsEnabled = on }
                        if on { RecallHaptics.success(enabled: true) }
                    }
                    RecallSettingsDivider()
                    RecallSwitchRow(
                        icon: "speaker.wave.2",
                        iconBg: palette.subtle,
                        iconTint: palette.muted,
                        title: s.soundsTitle,
                        subtitle: store.settings.soundsEnabled ? s.soundsOnSub : s.soundsOffSub,
                        isOn: store.settings.soundsEnabled
                    ) { on in
                        store.updateSettings { $0.soundsEnabled = on }
                    }
                    RecallSettingsDivider()
                    RecallSwitchRow(
                        icon: "eye",
                        iconBg: palette.subtle,
                        iconTint: palette.muted,
                        title: s.showImmediatelyTitle,
                        subtitle: s.showImmediatelySub,
                        isOn: store.settings.showAnswerImmediately
                    ) { on in
                        store.updateSettings { $0.showAnswerImmediately = on }
                    }
                }
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                // Look
                VStack(alignment: .leading, spacing: 14) {
                    Text(s.lookSection)
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.muted)
                        .padding(.horizontal, 16)

                    themeSegments(s)

                    HStack(spacing: 10) {
                        Text("A")
                            .font(RecallType.inter(14))
                            .foregroundStyle(palette.muted)
                        Slider(
                            value: Binding(
                                get: { store.settings.fontScale ?? 1.0 },
                                set: { v in store.updateSettings { $0.fontScale = (v * 100).rounded() / 100 } }
                            ),
                            in: 0.85...1.25,
                            step: 0.05
                        )
                        .tint(palette.primary)
                        Text("A")
                            .font(RecallType.inter(22))
                            .foregroundStyle(palette.muted)
                    }
                    .padding(.horizontal, 16)

                    RecallSettingsDivider()

                    RecallSwitchRow(
                        icon: "moon",
                        iconBg: Color(hex: 0x151412),
                        iconTint: .white,
                        title: s.trueBlackTitle,
                        subtitle: store.settings.themeMode == .light ? s.trueBlackHint : s.trueBlackSub,
                        isOn: store.settings.trueBlack
                    ) { on in
                        store.updateSettings { $0.trueBlack = on }
                    }

                    RecallSettingsDivider()

                    Button {
                        store.push(.languagePicker)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "globe")
                                .font(.system(size: 18, weight: .regular))
                                .foregroundStyle(palette.onSkyContainer)
                                .frame(width: 40, height: 40)
                                .background(palette.skyContainer)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) {
                                Text(s.languageTitle)
                                    .font(RecallType.titleSmall)
                                    .foregroundStyle(palette.ink)
                                Text(currentLanguageLabel)
                                    .font(RecallType.bodySmall)
                                    .foregroundStyle(palette.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 15, weight: .regular))
                                .foregroundStyle(palette.muted)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 14)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                // Storage
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 12) {
                        Image(systemName: "sdcard")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(palette.onLimeContainer)
                            .frame(width: 44, height: 44)
                            .background(palette.limeContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(storageText)
                                .font(RecallType.titleSmall)
                                .foregroundStyle(palette.ink)
                            Text(s.savedOfflineSub)
                                .font(RecallType.bodySmall)
                                .foregroundStyle(palette.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack(spacing: 10) {
                        Button {
                            if let url = store.exportAllJsonUrl() { shareURL = url }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "arrow.down.circle")
                                    .font(.system(size: 16, weight: .regular))
                                Text(s.exportAll)
                                    .font(RecallType.labelLarge)
                            }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(palette.ink)
                            .background(palette.subtle)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(RecallPressStyle())
                        .disabled(exams.isEmpty)

                        Button {
                            showClearDialog = true
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "trash")
                                    .font(.system(size: 16, weight: .regular))
                                Text(s.clearBtn)
                                    .font(RecallType.labelLarge)
                            }
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .foregroundStyle(palette.ink)
                            .background(palette.subtle)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(RecallPressStyle())
                        .disabled(exams.isEmpty)
                    }
                }
                .padding(16)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                VStack(spacing: 2) {
                    Text(s.settingsFooter1)
                    Text(s.settingsFooter2)
                }
                .font(RecallType.bodySmall)
                .foregroundStyle(palette.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.top, 6)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 108)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
        .alert(s.clearDialogTitle, isPresented: $showClearDialog) {
            Button(s.cancel, role: .cancel) {}
            Button(s.clearAllConfirm, role: .destructive) {
                store.clearAllData()
            }
        } message: {
            Text("\(exams.count) · \(s.savedOfflineSub)")
        }
        .sheet(item: Binding(
            get: { shareURL.map(ShareItem.init) },
            set: { if $0 == nil { shareURL = nil } }
        )) { item in
            ShareSheet(items: [item.url])
        }
    }

    private func themeSegments(_ s: RecallStrings) -> some View {
        HStack(spacing: 0) {
            segment(s.themeSystem, mode: .system, first: true, last: false)
            segment(s.themeLight, mode: .light, first: false, last: false)
            segment(s.themeDark, mode: .dark, first: false, last: true)
        }
        .padding(.horizontal, 16)
    }

    private func segment(_ label: String, mode: ThemeModeOption, first: Bool, last: Bool) -> some View {
        let selected = store.settings.themeMode == mode
        return Button {
            store.updateSettings { $0.themeMode = mode }
            RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
        } label: {
            Text(label)
                .font(RecallType.labelLarge)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 42)
                .foregroundStyle(selected ? Color.white : palette.ink)
                .background(selected ? palette.primary : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct ShareItem: Identifiable {
    let url: URL
    var id: String { url.absoluteString }
}

// MARK: - Language picker

struct LanguagePickerView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        let code = store.settings.languageCode
        let followSystem = code == "system"

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    RecallCircleBackButton { store.pop() }
                    Text(s.languageTitle)
                        .font(RecallType.titleMedium)
                        .foregroundStyle(palette.ink)
                    Spacer()
                    Spacer().frame(width: 48)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(s.anyLanguageTitle)
                        .font(RecallType.displaySmall)
                        .foregroundStyle(palette.ink)
                    Text(s.anyLanguageSub)
                        .font(RecallType.bodyMedium)
                        .foregroundStyle(palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                RecallSwitchRow(
                    icon: "iphone",
                    iconBg: palette.violetSoft,
                    iconTint: palette.onVioletSoft,
                    title: s.followPhoneLanguage,
                    subtitle: followSystem ? s.themeSystem : s.languageTitle,
                    isOn: followSystem
                ) { on in
                    setLanguage(on ? "system" : "en")
                }
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                Text(s.appLanguageLabel)
                    .font(RecallType.labelSmall)
                    .foregroundStyle(palette.muted)
                    .padding(.top, 4)

                VStack(spacing: 0) {
                    languageRow("English", subtitle: "Left to right", selected: code == "en") {
                        setLanguage("en")
                    }
                    RecallSettingsDivider()
                    languageRow("العربية", subtitle: "Arabic · من اليمين لليسار (RTL)", selected: code == "ar") {
                        setLanguage("ar")
                    }
                }
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                HStack(spacing: 10) {
                    Image(systemName: "translate")
                        .font(.system(size: 16, weight: .regular))
                        .foregroundStyle(palette.muted)
                    Text(s.neverTranslatedNote)
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.subtle)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .padding(.top, 12)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
    }

    private func languageRow(_ title: String, subtitle: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(RecallType.titleMedium)
                        .foregroundStyle(palette.ink)
                    Text(subtitle)
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(palette.primary)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func setLanguage(_ code: String) {
        store.updateSettings { $0.languageCode = code }
        RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
        switch code {
        case "ar": store.showToast("Switched layout to Arabic (RTL)")
        case "en": store.showToast("Switched layout to English (LTR)")
        default: store.showToast("Following phone language")
        }
    }
}
