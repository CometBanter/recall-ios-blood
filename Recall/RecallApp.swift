import SwiftUI

@main
struct RecallApp: App {
    @StateObject private var store = RecallStore()
    @Environment(\.colorScheme) private var systemColorScheme

    private var preferredScheme: ColorScheme? {
        switch store.settings.themeMode {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(store)
                .preferredColorScheme(preferredScheme)
        }
    }
}

private struct RootContainerView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // Android applies a font-scale multiplier from settings; keep the same knob here.
        RecallType.scale = CGFloat(store.settings.fontScale ?? 1.0)

        let palette = RecallPalette.resolve(colorScheme: colorScheme, settings: store.settings)
        let strings = store.strings
        let direction: LayoutDirection = strings.isRtl ? .rightToLeft : .leftToRight

        ZStack(alignment: .bottom) {
            palette.background.ignoresSafeArea()

            if !store.settings.onboardingSeen {
                OnboardingView()
                    .transition(.opacity)
            } else {
                NavigationStack(path: $store.path) {
                    ZStack(alignment: .bottom) {
                        Group {
                            switch store.activeTab {
                            case .library: LibraryView()
                            case .importTab: ImportHubView()
                            case .progress: ProgressViewScreen()
                            case .settings: SettingsView()
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        if store.path.isEmpty {
                            RecallFloatingTabBar(
                                activeTab: store.activeTab,
                                strings: strings,
                                hapticsEnabled: store.settings.hapticsEnabled
                            ) { tab in
                                store.switchTab(tab)
                            }
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                    }
                    .navigationBarHidden(true)
                    .navigationDestination(for: AppScreen.self) { screen in
                        destinationView(for: screen)
                    }
                }
            }

            if let toast = store.toastMessage {
                ToastBannerView(message: toast)
                    .padding(.bottom, store.path.isEmpty && store.settings.onboardingSeen ? 88 : 34)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .environment(\.recallPalette, palette)
        .environment(\.layoutDirection, direction)
        .tint(palette.primary)
        .id(store.settings.fontScale ?? 1.0)
    }

    @ViewBuilder
    private func destinationView(for screen: AppScreen) -> some View {
        switch screen {
        case .importWizard: ImportWizardView()
        case .scoreBrowser: ScoreBrowserView()
        case .pasteBlocks: PasteBlocksView()
        case .newQuestion: NewQuestionView()
        case .pasteResultsPage: PasteResultsView()
        case .reviewAnswers: ReviewAnswersView()
        case .examDetail: ExamDetailView()
        case .quizRunner: QuizRunnerView()
        case .quizResults: QuizResultsView()
        case .quizMissed: QuizMissedView()
        case .jsonInspector: JsonInspectorView()
        case .languagePicker: LanguagePickerView()
        }
    }
}
