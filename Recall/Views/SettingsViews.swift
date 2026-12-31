import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showClearConfirm = false

    var body: some View {
        let s = store.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(s.settingsTitle)
                    .font(.largeTitle.weight(.black))
                    .foregroundStyle(palette.ink)

                RecallCard(padding: 16) {
                    VStack(spacing: 14) {
                        toggleRow(
                            title: s.hapticsTitle,
                            subtitle: s.hapticsSub,
                            isOn: Binding(
                                get: { store.settings.hapticsEnabled },
                                set: { v in store.updateSettings { $0.hapticsEnabled = v } }
                            )
                        )
                        Divider()
                        toggleRow(
                            title: s.soundsTitle,
                            subtitle: store.settings.soundsEnabled ? s.soundsOnSub : s.soundsOffSub,
                            isOn: Binding(
                                get: { store.settings.soundsEnabled },
                                set: { v in store.updateSettings { $0.soundsEnabled = v } }
                            )
                        )
                        Divider()
                        toggleRow(
                            title: s.showImmediatelyTitle,
                            subtitle: s.showImmediatelySub,
                            isOn: Binding(
                                get: { store.settings.showAnswerImmediately },
                                set: { v in store.updateSettings { $0.showAnswerImmediately = v } }
                            )
                        )
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text(s.lookSection)
                        .font(.caption.weight(.heavy))
                        .foregroundStyle(palette.muted)
                        .tracking(0.8)

                    RecallCard(padding: 16) {
                        VStack(spacing: 14) {
                            HStack(spacing: 8) {
                                themeButton(.system, label: s.themeSystem)
                                themeButton(.light, label: s.themeLight)
                                themeButton(.dark, label: s.themeDark)
                            }
                            Divider()
                            toggleRow(
                                title: s.trueBlackTitle,
                                subtitle: store.settings.themeMode == .light ? s.trueBlackHint : s.trueBlackSub,
                                isOn: Binding(
                                    get: { store.settings.trueBlack },
                                    set: { v in store.updateSettings { $0.trueBlack = v } }
                                )
                            )
                            Divider()
                            Button {
                                store.push(.languagePicker)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(s.languageTitle)
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(palette.ink)
                                        Text(languageLabel(s))
                                            .font(.caption)
                                            .foregroundStyle(palette.muted)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.forward")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(palette.muted)
                                }
                                .frame(minHeight: 44)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                RecallCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(s.savedOfflineSub)
                            .font(.caption)
                            .foregroundStyle(palette.muted)
                        HStack(spacing: 10) {
                            if let url = store.exportAllJsonUrl(), !store.store.exams.isEmpty {
                                ShareLink(item: url) {
                                    Label(s.exportAll, systemImage: "square.and.arrow.up")
                                }
                                .buttonStyle(RecallSecondaryButtonStyle())
                            }
                            Button(s.clearBtn, role: .destructive) {
                                showClearConfirm = true
                            }
                            .buttonStyle(RecallSecondaryButtonStyle())
                        }
                    }
                }

                VStack(spacing: 4) {
                    Text(s.settingsFooter1)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(palette.muted)
                    Text(s.settingsFooter2)
                        .font(.caption2)
                        .foregroundStyle(palette.muted.opacity(0.8))
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 6)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 108)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
        .confirmationDialog(s.clearDialogTitle, isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button(s.clearAllConfirm, role: .destructive) {
                store.clearAllData()
            }
            Button(s.cancel, role: .cancel) {}
        }
    }

    private func toggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(palette.ink)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(palette.muted)
            }
        }
        .tint(palette.primary)
    }

    private func themeButton(_ option: ThemeModeOption, label: String) -> some View {
        let active = store.settings.themeMode == option
        return Button {
            store.updateSettings { $0.themeMode = option }
        } label: {
            Text(label)
                .font(.caption.weight(.bold))
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(active ? palette.primary : palette.subtle)
                .foregroundStyle(active ? .white : palette.ink)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func languageLabel(_ s: RecallStrings) -> String {
        switch store.settings.languageCode {
        case "en": return "English"
        case "ar": return "العربية"
        default: return s.followPhoneLanguage
        }
    }
}

struct LanguagePickerView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                Text(s.languageTitle)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(palette.ink)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    RecallHeroCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(s.anyLanguageTitle)
                                .font(.title2.weight(.black))
                                .foregroundStyle(.white)
                            Text(s.anyLanguageSub)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.88))
                        }
                    }

                    languageRow("system", title: s.followPhoneLanguage, subtitle: "iPhone System")
                    languageRow("en", title: "English", subtitle: "Left to right")
                    languageRow("ar", title: "العربية", subtitle: "من اليمين إلى اليسار")

                    RecallCard(padding: 14) {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "info.circle.fill")
                                .foregroundStyle(palette.primary)
                            Text(s.neverTranslatedNote)
                                .font(.caption)
                                .foregroundStyle(palette.muted)
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func languageRow(_ code: String, title: String, subtitle: String) -> some View {
        let active = store.settings.languageCode == code
        return Button {
            store.updateSettings { $0.languageCode = code }
            RecallHaptics.lightTap(enabled: store.settings.hapticsEnabled)
        } label: {
            RecallCard(padding: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(palette.ink)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(palette.muted)
                    }
                    Spacer()
                    Image(systemName: active ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(active ? palette.primary : palette.muted)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
