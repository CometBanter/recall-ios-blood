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
            #if DEBUG
            if let idx = ProcessInfo.processInfo.arguments.firstIndex(of: "-flowtest"),
               idx + 1 < ProcessInfo.processInfo.arguments.count {
                FlowProbeView(mode: .importForm(ProcessInfo.processInfo.arguments[idx + 1]))
            } else if ProcessInfo.processInfo.arguments.contains("-flowcheck") {
                FlowProbeView(mode: .verify)
            } else if let shot = ProcessInfo.processInfo.arguments.firstIndex(of: "-screenshot").map({ i -> String in
                let args = ProcessInfo.processInfo.arguments
                return i + 1 < args.count ? args[i + 1] : "library"
            }) {
                ScreenshotRoot(screen: shot)
                    .preferredColorScheme(preferredScheme)
            } else {
                RootContainerView()
                    .environmentObject(store)
                    .preferredColorScheme(preferredScheme)
            }
            #else
            RootContainerView()
                .environmentObject(store)
                .preferredColorScheme(preferredScheme)
            #endif
        }
    }
}

struct RootContainerView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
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
                            .navigationBarBackButtonHidden(true)
                            .toolbar(.hidden, for: .navigationBar)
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
