import SwiftUI

struct ImportWizardView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let s = store.strings
        VStack(spacing: 0) {
            // Header
            HStack(spacing: 12) {
                RecallCircleBackButton {
                    handleBack()
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.stepOf(store.wizardStep.rawValue + 1, 5))
                        .font(.caption2.weight(.heavy))
                        .foregroundStyle(palette.primary)
                        .tracking(0.8)
                    Text(stepTitle(s))
                        .font(.headline.weight(.bold))
                        .foregroundStyle(palette.ink)
                }
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 10)

            // Progress track
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(palette.subtle)
                    Capsule()
                        .fill(palette.primary)
                        .frame(width: geo.size.width * CGFloat(store.wizardStep.rawValue + 1) / 5.0)
                        .animation(.easeOut(duration: 0.25), value: store.wizardStep)
                }
            }
            .frame(height: 6)
            .padding(.horizontal, 18)
            .padding(.bottom, 12)

            ScrollView {
                Group {
                    switch store.wizardStep {
                    case .linkInput: linkInputStep(s)
                    case .whatWeFound: whatWeFoundStep(s)
                    case .methodSelection: methodSelectionStep(s)
                    case .safetyCheck: safetyCheckStep(s)
                    case .liveLearning: liveLearningStep(s)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func handleBack() {
        switch store.wizardStep {
        case .linkInput: store.pop()
        case .whatWeFound: store.wizardStep = .linkInput
        case .methodSelection: store.wizardStep = .whatWeFound
        case .safetyCheck: store.wizardStep = .methodSelection
        case .liveLearning:
            if !store.isWizardBusy { store.wizardStep = .safetyCheck }
        }
    }

    private func stepTitle(_ s: RecallStrings) -> String {
        switch store.wizardStep {
        case .linkInput: return s.pasteFormLinkTitle
        case .whatWeFound: return s.whatWeFound
        case .methodSelection: return s.addTheAnswers
        case .safetyCheck: return s.safetyCheckTitle
        case .liveLearning: return s.learningAnswers
        }
    }

    // MARK: Step 1 — Link input
    @ViewBuilder
    private func linkInputStep(_ s: RecallStrings) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(s.pasteFormLinkSub)
                .font(.subheadline)
                .foregroundStyle(palette.muted)

            RecallCard(padding: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    TextField("https://docs.google.com/forms/d/e/…", text: $store.urlInput)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(14)
                        .background(palette.background)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )

                    HStack(spacing: 10) {
                        Button {
                            store.pasteUrlFromClipboard()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "doc.on.clipboard")
                                Text(s.pasteBtn)
                            }
                        }
                        .buttonStyle(RecallSecondaryButtonStyle())

                        if !store.urlInput.isEmpty {
                            Button("Clear") {
                                store.urlInput = ""
                            }
                            .buttonStyle(RecallSecondaryButtonStyle())
                        }
                    }
                }
            }

            if let errTitle = store.wizardErrorTitle, let errMsg = store.wizardErrorMessage {
                RecallCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(errTitle)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(palette.onCoralContainer)
                        Text(errMsg)
                            .font(.caption)
                            .foregroundStyle(palette.ink)
                    }
                }
            }

            Button {
                Task { await store.fetchFormStructure() }
            } label: {
                HStack(spacing: 10) {
                    if store.isWizardBusy {
                        SwiftUI.ProgressView().tint(.white)
                    }
                    Text(store.isWizardBusy ? store.wizardStage.rawValue : s.checkThisForm)
                }
            }
            .buttonStyle(RecallPrimaryButtonStyle())
            .disabled(store.isWizardBusy)
        }
    }

    // MARK: Step 2 — What we found
    @ViewBuilder
    private func whatWeFoundStep(_ s: RecallStrings) -> some View {
        if let bundle = store.fetchedBundle {
            VStack(alignment: .leading, spacing: 16) {
                RecallHeroCard {
                    VStack(alignment: .leading, spacing: 8) {
                        RecallStatusPill(
                            text: s.questionsCount(bundle.form.fields.count),
                            background: .white.opacity(0.2),
                            foreground: RecallColors.acidLime
                        )
                        BidiText(text: bundle.form.title, font: .title2, weight: .black, color: .white)
                        if let desc = bundle.form.description, !desc.isEmpty {
                            BidiText(text: desc, font: .caption, color: .white.opacity(0.85), lineLimit: 3)
                        }
                    }
                }

                RecallCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("PREVIEW")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(palette.muted)
                        ForEach(Array(bundle.form.fields.prefix(4).enumerated()), id: \.offset) { idx, field in
                            HStack(alignment: .top, spacing: 10) {
                                Text("\(idx + 1)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(palette.primary)
                                    .frame(width: 24, height: 24)
                                    .background(palette.violetSoft)
                                    .clipShape(Circle())
                                BidiText(text: field.title, font: .subheadline, color: palette.ink, lineLimit: 2)
                            }
                        }
                        if bundle.form.fields.count > 4 {
                            Text("+ \(bundle.form.fields.count - 4) more questions")
                                .font(.caption)
                                .foregroundStyle(palette.muted)
                        }
                    }
                }

                Button(s.addTheAnswers) {
                    store.wizardStep = .methodSelection
                }
                .buttonStyle(RecallPrimaryButtonStyle())

                Button(s.readQuestionsOnly) {
                    store.saveStructureOnlyAndReview()
                }
                .buttonStyle(RecallSecondaryButtonStyle())
            }
        }
    }

    // MARK: Step 3 — Method selection
    @ViewBuilder
    private func methodSelectionStep(_ s: RecallStrings) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(s.howShouldIGetAnswers)
                .font(.title2.weight(.black))
                .foregroundStyle(palette.ink)

            methodCard(
                title: s.learnItForMe,
                subtitle: "Sends one practice attempt and reads the score page automatically.",
                icon: "wand.and.stars",
                recommended: true
            ) {
                store.wizardStep = .safetyCheck
            }

            methodCard(
                title: s.myResultsPage,
                subtitle: "Open your own View Score page in an in-app browser or paste its text.",
                icon: "safari.fill",
                recommended: false
            ) {
                store.push(.pasteResultsPage)
            }

            methodCard(
                title: s.myAnswerKey,
                subtitle: "Paste Q/A/X/W answer key blocks directly.",
                icon: "key.fill",
                recommended: false
            ) {
                store.push(.pasteBlocks)
            }

            methodCard(
                title: s.typeThemMyself,
                subtitle: "Save questions now and tap each one to mark the right answer.",
                icon: "hand.tap.fill",
                recommended: false
            ) {
                store.saveStructureOnlyAndReview()
            }
        }
    }

    private func methodCard(
        title: String,
        subtitle: String,
        icon: String,
        recommended: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            RecallCard(padding: 16) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(recommended ? palette.limeContainer : palette.violetSoft)
                            .frame(width: 46, height: 46)
                        Image(systemName: icon)
                            .foregroundStyle(recommended ? palette.onLimeContainer : palette.primary)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(palette.ink)
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(palette.muted)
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

    // MARK: Step 4 — Safety check
    @ViewBuilder
    private func safetyCheckStep(_ s: RecallStrings) -> some View {
        if let bundle = store.fetchedBundle {
            let report = bundle.safetyReport
            let needsEmail = bundle.form.metadata.requiresEmailCollection
            VStack(alignment: .leading, spacing: 16) {
                Text(report.isSafeToAutoLearn
                     ? s.safeToPractise
                     : (needsEmail ? s.enterYourEmailTitle : s.cantAutoLearnTitle))
                    .font(.title2.weight(.black))
                    .foregroundStyle(palette.ink)

                RecallCard(padding: 16) {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(report.rules) { rule in
                            HStack(spacing: 10) {
                                Image(systemName: rule.passed ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .foregroundStyle(rule.passed ? palette.onLimeContainer : palette.onCoralContainer)
                                Text(rule.label)
                                    .font(.subheadline)
                                    .foregroundStyle(palette.ink)
                            }
                        }
                    }
                }

                if needsEmail {
                    TextField(s.yourEmailOptionalLabel, text: $store.fallbackEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(14)
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )
                }

                Button(s.sendOneAttempt) {
                    Task { await store.startAutoLearn() }
                }
                .buttonStyle(RecallPrimaryButtonStyle())

                Button(s.cancel) {
                    store.wizardStep = .methodSelection
                }
                .buttonStyle(RecallSecondaryButtonStyle())
            }
        }
    }

    // MARK: Step 5 — Live learning
    @ViewBuilder
    private func liveLearningStep(_ s: RecallStrings) -> some View {
        VStack(spacing: 18) {
            RecallHeroCard {
                VStack(spacing: 14) {
                    SwiftUI.ProgressView()
                        .scaleEffect(1.3)
                        .tint(RecallColors.acidLime)
                    Text(store.wizardStage.rawValue)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                    if store.liveTotalCount > 0 {
                        Text("\(store.liveMatchedCount) / \(store.liveTotalCount) learned")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(RecallColors.acidLime)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            if !store.liveLearnedItems.isEmpty {
                RecallCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(store.liveLearnedItems) { item in
                            HStack(spacing: 10) {
                                Text("Q\(item.questionNumber)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(palette.onLimeContainer)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(palette.limeContainer)
                                    .clipShape(Capsule())
                                BidiText(text: item.title, font: .caption, color: palette.ink, lineLimit: 1)
                                Text(item.badge)
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(palette.primary)
                            }
                        }
                    }
                }
            }
        }
    }
}
