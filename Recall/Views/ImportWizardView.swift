import SwiftUI

struct ImportWizardView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var selectedMethod = "auto"
    @State private var showAllPreview = false

    var body: some View {
        let s = store.strings

        VStack(spacing: 0) {
            HStack {
                RecallCircleBackButton { handleBack() }
                Spacer()
                switch store.wizardStep {
                case .linkInput: RecallStepDots(currentStep: 0)
                case .whatWeFound: RecallStepDots(currentStep: 1)
                case .methodSelection: RecallStepDots(currentStep: 2)
                case .safetyCheck:
                    Text(s.safetyCheckTitle)
                        .font(RecallType.titleSmall)
                        .foregroundStyle(palette.muted)
                case .liveLearning:
                    Spacer().frame(width: 48)
                }
                Spacer()
                Spacer().frame(width: 48)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    switch store.wizardStep {
                    case .linkInput: linkStep(s)
                    case .whatWeFound: foundStep(s)
                    case .methodSelection: methodStep(s)
                    case .safetyCheck: safetyStep(s)
                    case .liveLearning: liveStep(s)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
        }
        .background(palette.background.ignoresSafeArea())
    }

    private func handleBack() {
        switch store.wizardStep {
        case .linkInput: store.pop()
        case .whatWeFound: store.wizardStep = .linkInput
        case .methodSelection: store.wizardStep = .whatWeFound
        case .safetyCheck: store.wizardStep = .methodSelection
        case .liveLearning: if !store.isWizardBusy { store.wizardStep = .safetyCheck }
        }
    }

    // MARK: - Step 1

    private func linkStep(_ s: RecallStrings) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(s.stepOf(1, 3))
                    .font(RecallType.labelSmall)
                    .foregroundStyle(palette.muted)
                Text(s.pasteFormLinkTitle)
                    .font(RecallType.displaySmall)
                    .foregroundStyle(palette.ink)
                Text(s.pasteFormLinkSub)
                    .font(RecallType.bodyMedium)
                    .foregroundStyle(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "link")
                        .font(.system(size: 17, weight: .regular))
                        .foregroundStyle(palette.onVioletSoft)
                        .frame(width: 38, height: 38)
                        .background(palette.violetSoft)
                        .clipShape(Circle())

                    TextField("docs.google.com/forms/d/e/...", text: Binding(
                        get: { store.urlInput },
                        set: { store.urlInput = $0 }
                    ))
                    .font(RecallType.bodyMedium)
                    .keyboardType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .disabled(store.isWizardBusy)

                    Button {
                        store.pasteUrlFromClipboard()
                    } label: {
                        Text(s.pasteBtn)
                            .font(RecallType.labelLarge)
                            .padding(.horizontal, 16)
                            .frame(height: 48)
                            .foregroundStyle(palette.background)
                            .background(palette.ink)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())
                }
                .padding(.leading, 10)
                .padding(.trailing, 8)
                .padding(.vertical, 6)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                if let err = store.wizardErrorTitle {
                    Text(err)
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.onCoralContainer)
                        .padding(.top, 6)
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(s.submitJunkTitle)
                            .font(RecallType.titleSmall)
                            .foregroundStyle(palette.ink)
                        Text(s.submitJunkSub)
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.trailing, 8)

                    Toggle("", isOn: Binding(
                        get: { store.submitJunkAttempt },
                        set: { store.submitJunkAttempt = $0 }
                    ))
                    .labelsHidden()
                    .tint(palette.primary)
                }

                if store.submitJunkAttempt {
                    HStack(spacing: 8) {
                        Image(systemName: "envelope")
                            .font(.system(size: 16, weight: .regular))
                            .foregroundStyle(palette.primary)
                        TextField("you@example.com", text: Binding(
                            get: { store.fallbackEmail },
                            set: { store.fallbackEmail = $0 }
                        ))
                        .font(RecallType.bodyMedium)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    }
                    .padding(12)
                    .background(palette.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(palette.outline, lineWidth: 1)
                    )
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

            if let title = store.wizardErrorTitle, let message = store.wizardErrorMessage {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(RecallType.titleSmall)
                        .foregroundStyle(palette.onCoralContainer)
                    Text(message)
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.onCoralContainer)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.coralContainer)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }

            let recents = Array(store.store.exams.prefix(2))
            if !recents.isEmpty {
                Text(s.recentlyImported)
                    .font(RecallType.titleSmall)
                    .foregroundStyle(palette.ink)
                ForEach(recents) { exam in
                    Button {
                        store.openExam(exam)
                    } label: {
                        HStack(spacing: 12) {
                            RecallCategoryIcon(title: exam.title, size: 40)
                            BidiText(
                                text: exam.title,
                                font: RecallType.titleSmall,
                                color: palette.ink,
                                lineLimit: 1
                            )
                            Text("\(exam.totalQuestions) Qs")
                                .font(RecallType.labelSmall)
                                .foregroundStyle(palette.muted)
                        }
                        .padding(12)
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(palette.muted)
                    Text(s.isRtl ? "يستخدم طريقة Form2JSON لروابط Google Forms العامة." : "Uses Form2JSON logic for public Google Forms links.")
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.muted)
                }

                Button {
                    Task { await store.fetchFormStructure() }
                } label: {
                    HStack(spacing: 8) {
                        if store.isWizardBusy {
                            ProgressView()
                                .tint(.white)
                            Text(s.extractingAnswers)
                                .font(RecallType.titleMedium)
                        } else {
                            Text(store.submitJunkAttempt ? s.getExamAnswers : s.readQuestionsOnly)
                                .font(RecallType.titleMedium)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 17, weight: .semibold))
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(Color.white)
                    .background(palette.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())
                .disabled(store.isWizardBusy || store.urlInput.trimmingCharacters(in: .whitespaces).isEmpty)

                Button {
                    store.wizardStep = .whatWeFound
                } label: {
                    Text(s.previewStepByStep)
                        .font(RecallType.labelLarge)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .foregroundStyle(palette.primary)
                }
                .buttonStyle(.plain)
                .disabled(store.urlInput.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
    }

    // MARK: - Step 2

    private func foundStep(_ s: RecallStrings) -> some View {
        guard let bundle = store.fetchedBundle else {
            return AnyView(EmptyView())
        }
        let form = bundle.form
        let grouped = Dictionary(grouping: form.fields) { $0.type.displayLabel }
            .map { (label: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
        let preview = showAllPreview ? form.fields : Array(form.fields.prefix(3))

        return AnyView(
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(s.stepOf(2, 3))
                        .font(RecallType.labelSmall)
                        .foregroundStyle(palette.muted)
                    Text(s.whatWeFound)
                        .font(RecallType.displaySmall)
                        .foregroundStyle(palette.ink)
                    HStack(spacing: 10) {
                        Text("\(form.fields.count)")
                            .font(RecallType.displaySmall)
                            .foregroundStyle(palette.ink)
                        Text(
                            s.isRtl
                                ? "سؤالاً\nفي \(grouped.count) أنواع"
                                : "questions\nin \(grouped.count) type\(grouped.count == 1 ? "" : "s")"
                        )
                        .font(RecallType.bodyMedium)
                        .foregroundStyle(palette.muted)
                    }
                    .padding(.top, 4)
                }

                HStack(spacing: 10) {
                    ForEach(Array(grouped.prefix(2).enumerated()), id: \.offset) { idx, entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(entry.count)")
                                .font(RecallType.headlineMedium)
                                .foregroundStyle(idx == 0 ? palette.onVioletSoft : palette.onLimeContainer)
                            Text(entry.label)
                                .font(RecallType.labelMedium)
                                .foregroundStyle(idx == 0 ? palette.onVioletSoft : palette.onLimeContainer)
                                .lineLimit(1)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(idx == 0 ? palette.violetSoft : palette.limeContainer)
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                }

                HStack {
                    Text(showAllPreview ? "All \(form.fields.count)" : "First three")
                        .font(RecallType.titleSmall)
                        .foregroundStyle(palette.ink)
                    Spacer()
                    if form.fields.count > 3 {
                        Button {
                            showAllPreview.toggle()
                        } label: {
                            Text(showAllPreview ? "Show less" : "See all \(form.fields.count)")
                                .font(RecallType.labelLarge)
                                .foregroundStyle(palette.primary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                VStack(spacing: 0) {
                    ForEach(Array(preview.enumerated()), id: \.offset) { idx, field in
                        HStack(alignment: .top, spacing: 10) {
                            Text(String(format: "%02d", idx + 1))
                                .font(RecallType.labelMedium)
                                .foregroundStyle(palette.muted)
                            VStack(alignment: .leading, spacing: 6) {
                                BidiText(
                                    text: field.title,
                                    font: RecallType.bodyMedium,
                                    color: palette.ink
                                )
                                Text(field.choices.isEmpty ? field.type.displayLabel : "\(field.choices.count) choices")
                                    .font(RecallType.labelSmall)
                                    .foregroundStyle(field.choices.count == 2 ? palette.onLimeContainer : palette.onVioletSoft)
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 3)
                                    .background(field.choices.count == 2 ? palette.limeContainer : palette.violetSoft)
                                    .clipShape(Capsule())
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .padding(14)
                        if idx < preview.count - 1 {
                            Rectangle().fill(palette.outline).frame(height: 1)
                        }
                    }
                }
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                Text("Answers found: 0 of \(form.fields.count). You add them in the next step.")
                    .font(RecallType.bodySmall)
                    .foregroundStyle(palette.onCoralContainer)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.coralContainer)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                Button {
                    store.wizardStep = .methodSelection
                } label: {
                    HStack(spacing: 8) {
                        Text(s.addTheAnswers)
                            .font(RecallType.titleMedium)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(Color.white)
                    .background(palette.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        )
    }

    // MARK: - Step 3

    private func methodStep(_ s: RecallStrings) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(s.stepOf(3, 3))
                    .font(RecallType.labelSmall)
                    .foregroundStyle(palette.muted)
                Text(s.howShouldIGetAnswers)
                    .font(RecallType.displaySmall)
                    .foregroundStyle(palette.ink)
            }

            Button {
                selectedMethod = "auto"
            } label: {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 19, weight: .regular))
                            .foregroundStyle(Color.white)
                            .frame(width: 46, height: 46)
                            .background(palette.primary)
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 8) {
                                Text(s.learnItForMe)
                                    .font(RecallType.titleMedium)
                                    .foregroundStyle(palette.ink)
                                Text(s.isRtl ? "محاولة واحدة" : "1 attempt")
                                    .font(RecallType.labelSmall)
                                    .foregroundStyle(palette.onVioletSoft)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(palette.violetSoft)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            }
                            Text(
                                s.isRtl
                                    ? "يجيب Recall مرة واحدة كضيف، ويقرأ الإجابات المنشورة من صفحة النتائج."
                                    : "Recall answers once as Guest, reads released answers off the results page and keeps them."
                            )
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                            .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if selectedMethod == "auto" {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 20, weight: .regular))
                                .foregroundStyle(palette.primary)
                        }
                    }
                    HStack(spacing: 6) {
                        miniTag(s.isRtl ? "بلا تسجيل دخول" : "no sign-in")
                        miniTag(s.isRtl ? "بلا بريد" : "no email")
                        miniTag(s.isRtl ? "بلا اسم" : "no name")
                    }
                }
                .padding(16)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(selectedMethod == "auto" ? palette.primary : palette.outline,
                                lineWidth: selectedMethod == "auto" ? 2 : 1)
                )
            }
            .buttonStyle(.plain)

            methodCard(
                icon: "key",
                iconBg: palette.limeContainer,
                iconTint: palette.onLimeContainer,
                title: s.myAnswerKey,
                subtitle: s.isRtl ? "الصق كتل Q/A/X/W بسرعة" : "Paste Q/A/X/W text blocks quickly",
                selected: selectedMethod == "paste_key"
            ) { selectedMethod = "paste_key" }

            methodCard(
                icon: "checklist",
                iconBg: palette.skyContainer,
                iconTint: palette.onSkyContainer,
                title: s.myResultsPage,
                subtitle: s.isRtl ? "الصق صفحة HTML التي حصلت عليها بعد الإرسال" : "Paste the HTML page you got after submitting",
                selected: selectedMethod == "paste_results"
            ) { selectedMethod = "paste_results" }

            methodCard(
                icon: "square.and.pencil",
                iconBg: palette.subtle,
                iconTint: palette.muted,
                title: s.typeThemMyself,
                subtitle: s.isRtl ? "نقرة لكل سؤال وتخطَّ الباقي" : "One tap per question, skip the rest",
                selected: selectedMethod == "manual"
            ) { selectedMethod = "manual" }

            VStack(spacing: 6) {
                Button {
                    switch selectedMethod {
                    case "auto": store.wizardStep = .safetyCheck
                    case "paste_key": store.push(.pasteBlocks)
                    case "paste_results": store.push(.pasteResultsPage)
                    default: store.saveStructureOnlyAndReview()
                    }
                } label: {
                    HStack(spacing: 8) {
                        Text(selectedMethod == "auto" ? s.checkThisForm : (s.isRtl ? "متابعة" : "Continue"))
                            .font(RecallType.titleMedium)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 17, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 56)
                    .foregroundStyle(Color.white)
                    .background(palette.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())

                Text("Recall checks the form's rules before it sends anything.")
                    .font(RecallType.labelSmall)
                    .foregroundStyle(palette.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
            }
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
    }

    private func miniTag(_ text: String) -> some View {
        Text(text)
            .font(RecallType.labelSmall)
            .foregroundStyle(palette.onLimeContainer)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(palette.limeContainer)
            .clipShape(Capsule())
    }

    private func methodCard(
        icon: String,
        iconBg: Color,
        iconTint: Color,
        title: String,
        subtitle: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(iconTint)
                    .frame(width: 44, height: 44)
                    .background(iconBg)
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(RecallType.titleSmall)
                        .foregroundStyle(palette.ink)
                    Text(subtitle)
                        .font(RecallType.bodySmall)
                        .foregroundStyle(palette.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: selected ? "checkmark.circle.fill" : "chevron.right")
                    .font(.system(size: selected ? 20 : 15, weight: .regular))
                    .foregroundStyle(selected ? palette.primary : palette.muted)
            }
            .padding(14)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(selected ? palette.primary : palette.outline, lineWidth: selected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Safety check

    private func safetyStep(_ s: RecallStrings) -> some View {
        guard let bundle = store.fetchedBundle else { return AnyView(EmptyView()) }
        let report = bundle.safetyReport
        let signInPassed = report.rules.first { $0.id == "no_signin" }?.passed ?? true
        let requiresEmail = bundle.form.metadata.requiresEmailCollection || bundle.form.fields.contains { $0.isEmailField }
        let canProceedWithOwnEmail = signInPassed && requiresEmail
        let canSend = signInPassed

        return AnyView(
            VStack(alignment: .leading, spacing: 14) {
                if report.isSafeToAutoLearn && !requiresEmail {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.safeToPractise)
                            .font(RecallType.displaySmall)
                            .foregroundStyle(palette.ink)
                        Text(s.isRtl ? "فحص Recall إعدادات النموذج قبل إرسال أي شيء." : "Recall checked the form's own settings before sending anything.")
                            .font(RecallType.bodyMedium)
                            .foregroundStyle(palette.muted)
                    }
                } else if canProceedWithOwnEmail {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.enterYourEmailTitle)
                            .font(RecallType.headlineMedium)
                            .foregroundStyle(palette.ink)
                        Text(s.isRtl
                             ? "هذا النموذج يطلب بريداً إلكترونياً. أدخل بريدك لإرسال محاولة واحدة بطريقة Form2JSON وقراءة الإجابات المنشورة."
                             : "This form asks for an email address. Enter your own email to submit one attempt using Form2JSON logic and read any released answers.")
                            .font(RecallType.bodyMedium)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else if signInPassed {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.readyForm2JsonTitle)
                            .font(RecallType.headlineMedium)
                            .foregroundStyle(palette.ink)
                        Text(s.isRtl
                             ? "وُجدت تحذيرات أمان بالأسفل، لكن لا يتطلب تسجيل دخول. يمكنك إرسال محاولة واحدة أو إدخال الإجابات يدوياً."
                             : "One or more heuristic warnings were found below, but no sign-in is required. You can still send one attempt or enter answers manually.")
                            .font(RecallType.bodyMedium)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } else {
                    HStack(spacing: 12) {
                        Image(systemName: "shield.fill")
                            .font(.system(size: 22, weight: .regular))
                            .foregroundStyle(palette.onCoralContainer)
                            .frame(width: 50, height: 50)
                            .background(palette.coralContainer)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        Text(s.cantAutoLearnTitle)
                            .font(RecallType.headlineMedium)
                            .foregroundStyle(palette.ink)
                    }
                }

                VStack(spacing: 0) {
                    ForEach(Array(report.rules.enumerated()), id: \.offset) { idx, rule in
                        let emailOnly = !rule.passed && rule.id == "no_email" && signInPassed
                        HStack(spacing: 12) {
                            Image(systemName: rule.passed ? "checkmark.circle.fill" : (emailOnly ? "envelope" : "xmark.circle.fill"))
                                .font(.system(size: 20, weight: .regular))
                                .foregroundStyle(rule.passed ? palette.onLimeContainer : (emailOnly ? palette.primary : palette.onCoralContainer))
                            Text(emailOnly
                                 ? (s.isRtl ? "يجمع عناوين البريد — أدخل بريدك بالأسفل" : "Collects email addresses — enter yours below")
                                 : rule.label)
                                .font(RecallType.bodyMedium)
                                .foregroundStyle(palette.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if idx < report.rules.count - 1 {
                            Rectangle().fill(palette.outline).frame(height: 1)
                        }
                    }
                }
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )

                if canProceedWithOwnEmail {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(s.isRtl ? "بريدك الإلكتروني" : "YOUR EMAIL ADDRESS")
                            .font(RecallType.labelSmall)
                            .foregroundStyle(palette.muted)
                        HStack(spacing: 8) {
                            Image(systemName: "envelope")
                                .font(.system(size: 16, weight: .regular))
                                .foregroundStyle(palette.primary)
                            TextField("you@example.com", text: Binding(
                                get: { store.fallbackEmail },
                                set: { store.fallbackEmail = $0 }
                            ))
                            .font(RecallType.bodyMedium)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                        }
                        .padding(12)
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )
                        Text(s.isRtl
                             ? "يُرسل مرة واحدة مع هذا النموذج فقط ولا يُحفظ أو يُشارك."
                             : "Only sent in this one submission to the form. Never saved or shared.")
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.muted)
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

                if canSend {
                    let email = store.fallbackEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s.whatWillHappen)
                            .font(RecallType.labelSmall)
                            .foregroundStyle(Color.white.opacity(0.65))
                        Text(
                            requiresEmail && !email.isEmpty
                                ? "One attempt using your email (\(email)). Recall reads the released answers from the results page, then never submits to this form again."
                                : (requiresEmail
                                   ? "One attempt using the email you enter above. Recall reads the released answers from the results page, then never submits to this form again."
                                   : "One attempt, submitted as Guest. Recall reads the released answers from the results page, then never submits to this form again.")
                        )
                        .font(RecallType.bodyMedium)
                        .foregroundStyle(Color.white)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(hex: 0x151412))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                } else {
                    HStack(spacing: 10) {
                        Image(systemName: "shield.fill")
                            .font(.system(size: 18, weight: .regular))
                            .foregroundStyle(palette.onLimeContainer)
                        Text("No attempt was sent. The form is untouched, and nothing with your name went anywhere.")
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.onLimeContainer)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.limeContainer)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                }

                VStack(spacing: 8) {
                    if canSend {
                        Button {
                            Task { await store.startAutoLearn() }
                        } label: {
                            HStack(spacing: 6) {
                                Text(s.sendOneAttempt)
                                    .font(RecallType.titleMedium)
                                Image(systemName: "bolt")
                                    .font(.system(size: 16, weight: .regular))
                            }
                            .frame(maxWidth: .infinity, minHeight: 56)
                            .foregroundStyle(Color.white)
                            .background(palette.primary)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(RecallPressStyle())

                        if canProceedWithOwnEmail {
                            Button {
                                store.push(.pasteBlocks)
                            } label: {
                                Text(s.pasteAnswerKey)
                                    .font(RecallType.titleSmall)
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .foregroundStyle(palette.ink)
                                    .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                            }
                            .buttonStyle(RecallPressStyle())
                        } else {
                            Button {
                                store.pop()
                            } label: {
                                Text(s.cancel)
                                    .font(RecallType.labelLarge)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .foregroundStyle(palette.primary)
                            }
                            .buttonStyle(.plain)
                        }
                    } else {
                        Button {
                            store.push(.pasteBlocks)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "key")
                                    .font(.system(size: 16, weight: .regular))
                                Text(s.pasteAnswerKey)
                                    .font(RecallType.titleMedium)
                            }
                            .frame(maxWidth: .infinity, minHeight: 54)
                            .foregroundStyle(Color.white)
                            .background(palette.primary)
                            .clipShape(Capsule())
                        }
                        .buttonStyle(RecallPressStyle())

                        Button {
                            store.saveStructureOnlyAndReview()
                        } label: {
                            Text(s.typeManually)
                                .font(RecallType.titleSmall)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .foregroundStyle(palette.ink)
                                .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                        }
                        .buttonStyle(RecallPressStyle())
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 16)
            }
        )
    }

    // MARK: - Live learning

    private func liveStep(_ s: RecallStrings) -> some View {
        let total = max(store.liveTotalCount, 1)
        let pct = store.liveTotalCount > 0
            ? min(max(Int(Double(store.liveMatchedCount) / Double(total) * 100), 5), 100)
            : 40
        let stages = ExtractionStage.allCases
        let usedOwnEmail = !store.fallbackEmail.trimmingCharacters(in: .whitespaces).isEmpty

        return VStack(alignment: .leading, spacing: 16) {
            RecallScoreRing(
                percentage: pct,
                subtitle: "\(store.liveMatchedCount) answers",
                useLimeAccent: false,
                onDarkSurface: false,
                size: 152,
                strokeWidth: 12
            )
            .frame(maxWidth: .infinity)

            VStack(spacing: 2) {
                Text(s.learningAnswers)
                    .font(RecallType.headlineMedium)
                    .foregroundStyle(palette.ink)
                Text(usedOwnEmail ? s.attemptUsingYourEmail : s.attemptAsGuest)
                    .font(RecallType.bodySmall)
                    .foregroundStyle(palette.muted)
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(stages.enumerated()), id: \.offset) { idx, stage in
                    let currentIdx = stages.firstIndex(of: store.wizardStage) ?? 0
                    HStack(spacing: 10) {
                        if idx < currentIdx {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 18, weight: .regular))
                                .foregroundStyle(palette.onLimeContainer)
                        } else if idx == currentIdx {
                            ProgressView().scaleEffect(0.7)
                        } else {
                            Circle().fill(palette.outline).frame(width: 12, height: 12)
                        }
                        Text(stage.rawValue)
                            .font(RecallType.bodyMedium)
                            .foregroundStyle(idx == currentIdx ? palette.primary : palette.ink)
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

            if !store.liveLearnedItems.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(store.liveLearnedItems) { entry in
                        HStack(spacing: 8) {
                            Text("Q\(entry.questionNumber)")
                                .font(RecallType.labelSmall)
                                .foregroundStyle(palette.muted)
                            BidiText(
                                text: entry.title,
                                font: RecallType.bodySmall,
                                color: palette.ink,
                                lineLimit: 1
                            )
                            Text(entry.badge)
                                .font(RecallType.labelSmall)
                                .foregroundStyle(palette.onLimeContainer)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(palette.limeContainer)
                                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(palette.surface)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )
            }

            let hasScoreContext = store.scoreContext.map { $0.viewScoreUrl != nil || $0.confirmationHtml != nil } ?? false
            if hasScoreContext {
                Button {
                    store.openScoreBrowser(fromExamDetail: false)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "checklist")
                            .font(.system(size: 18, weight: .regular))
                        Text(s.isRtl ? "تحقّق من النتيجة الآن" : "Check your score")
                            .font(RecallType.titleMedium)
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .foregroundStyle(Color.white)
                    .background(palette.primary)
                    .clipShape(Capsule())
                }
                .buttonStyle(RecallPressStyle())
            }
        }
        .padding(.vertical, 12)
    }
}
