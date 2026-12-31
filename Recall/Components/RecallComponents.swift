import SwiftUI

struct RecallHeroCard<Content: View>: View {
    @Environment(\.recallPalette) private var palette
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack(alignment: .topTrailing) {
            LinearGradient(
                colors: [palette.heroStart, palette.heroEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(palette.heroOrb.opacity(0.32))
                .frame(width: 190, height: 190)
                .offset(x: 64, y: -72)
            Circle()
                .fill(RecallColors.acidLime.opacity(0.18))
                .frame(width: 120, height: 120)
                .offset(x: -180, y: 120)
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

struct RecallCard<Content: View>: View {
    @Environment(\.recallPalette) private var palette
    var padding: CGFloat = 18
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )
    }
}

struct RecallCircleBackButton: View {
    @Environment(\.recallPalette) private var palette
    var systemName: String = "chevron.backward"
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(palette.ink)
                .frame(width: 44, height: 44)
                .background(palette.surface)
                .clipShape(Circle())
                .overlay(Circle().stroke(palette.outline, lineWidth: 1))
        }
        .frame(minWidth: 48, minHeight: 48)
        .contentShape(Circle())
        .accessibilityLabel("Back")
    }
}

struct RecallStatusPill: View {
    let text: String
    let background: Color
    let foreground: Color
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 5) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 11, weight: .bold))
            }
            Text(text)
                .font(.caption.weight(.bold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(background)
        .foregroundStyle(foreground)
        .clipShape(Capsule())
    }
}

struct RecallPrimaryButtonStyle: ButtonStyle {
    @Environment(\.recallPalette) private var palette
    var fill: Color? = nil
    var ink: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 18)
            .background((fill ?? palette.primary).opacity(configuration.isPressed ? 0.85 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.985 : 1.0)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct RecallSecondaryButtonStyle: ButtonStyle {
    @Environment(\.recallPalette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, 16)
            .background(palette.subtle.opacity(configuration.isPressed ? 0.7 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )
    }
}

struct RecallFloatingTabBar: View {
    @Environment(\.recallPalette) private var palette
    let activeTab: PrimaryTab
    let strings: RecallStrings
    let onSelect: (PrimaryTab) -> Void

    var body: some View {
        HStack(spacing: 4) {
            tabItem(.library, title: strings.navLibrary, icon: "books.vertical.fill", idleIcon: "books.vertical")
            tabItem(.importTab, title: strings.navImport, icon: "plus.circle.fill", idleIcon: "plus.circle")
            tabItem(.progress, title: strings.navProgress, icon: "chart.bar.fill", idleIcon: "chart.bar")
            tabItem(.settings, title: strings.navSettings, icon: "gearshape.fill", idleIcon: "gearshape")
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(palette.surface.opacity(0.96))
        .clipShape(Capsule())
        .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
        .shadow(color: Color.black.opacity(palette.isDark ? 0.35 : 0.08), radius: 18, x: 0, y: 8)
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private func tabItem(_ tab: PrimaryTab, title: String, icon: String, idleIcon: String) -> some View {
        let selected = activeTab == tab
        Button {
            onSelect(tab)
        } label: {
            VStack(spacing: 3) {
                Image(systemName: selected ? icon : idleIcon)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(.caption2.weight(selected ? .bold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(selected ? palette.primary : palette.muted)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(selected ? palette.violetSoft : Color.clear)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

struct ManualAnswerSheet: View {
    @Environment(\.recallPalette) private var palette
    @Environment(\.dismiss) private var dismiss

    let question: ExtractedQuestionJson
    let onSave: ([String]) -> Void

    @State private var selectedChoices: Set<String> = []
    @State private var typedAnswer: String = ""

    private var hasChoices: Bool {
        !question.choices.isEmpty &&
            question.type != QuestionType.shortAnswer.rawValue &&
            question.type != QuestionType.paragraph.rawValue
    }

    private var isMulti: Bool {
        question.type == QuestionType.checkboxes.rawValue || question.type == QuestionType.checkboxGrid.rawValue
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    BidiText(text: question.question, font: .headline, weight: .bold, color: palette.ink)

                    if hasChoices {
                        VStack(spacing: 10) {
                            ForEach(question.choices, id: \.self) { choice in
                                let picked = selectedChoices.contains(choice)
                                Button {
                                    if isMulti {
                                        if picked { selectedChoices.remove(choice) }
                                        else { selectedChoices.insert(choice) }
                                    } else {
                                        selectedChoices = [choice]
                                    }
                                } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: picked
                                              ? (isMulti ? "checkmark.square.fill" : "checkmark.circle.fill")
                                              : (isMulti ? "square" : "circle"))
                                            .foregroundStyle(picked ? palette.primary : palette.muted)
                                        BidiText(text: choice, font: .subheadline, weight: picked ? .semibold : .regular, color: palette.ink)
                                    }
                                    .padding(14)
                                    .background(picked ? palette.violetSoft : palette.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(picked ? palette.primary : palette.outline, lineWidth: 1.5)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    } else {
                        TextField("Correct answer", text: $typedAnswer)
                            .textFieldStyle(.plain)
                            .padding(14)
                            .background(palette.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(palette.outline, lineWidth: 1)
                            )
                    }

                    Button("Save answer") {
                        if hasChoices {
                            onSave(question.choices.filter { selectedChoices.contains($0) })
                        } else {
                            let trimmed = typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
                            onSave(trimmed.isEmpty ? [] : [trimmed])
                        }
                        dismiss()
                    }
                    .buttonStyle(RecallPrimaryButtonStyle())

                    if !question.answers.isEmpty {
                        Button("Clear answer") {
                            onSave([])
                            dismiss()
                        }
                        .buttonStyle(RecallSecondaryButtonStyle())
                    }
                }
                .padding(20)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Set answer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .onAppear {
            selectedChoices = Set(question.answers)
            typedAnswer = question.answers.first ?? ""
        }
    }
}

struct ToastBannerView: View {
    @Environment(\.recallPalette) private var palette
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(RecallColors.acidLime)
            Text(message)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Color(hex: 0x151412).opacity(0.94))
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 4)
    }
}
