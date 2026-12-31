import SwiftUI

// MARK: - Press feedback (mirrors Android bouncePressScale)

struct RecallPressStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.965

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1.0)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Hero card

/// Signature Recall gradient hero card with the translucent ambient orbs from the PDF.
struct RecallHeroCard<Content: View>: View {
    @Environment(\.recallPalette) private var palette
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [palette.heroStart, palette.heroEnd],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            GeometryReader { geo in
                let minSide = min(geo.size.width, geo.size.height)
                ZStack {
                    Circle()
                        .fill(palette.heroOrb.opacity(0.34))
                        .frame(width: minSide * 1.44, height: minSide * 1.44)
                        .position(x: geo.size.width * 0.92, y: geo.size.height * 0.85)
                    Circle()
                        .fill(Color.white.opacity(0.08))
                        .frame(width: minSide * 0.84, height: minSide * 0.84)
                        .position(x: geo.size.width * 0.86, y: geo.size.height * 0.14)
                }
            }
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

// MARK: - Card

struct RecallCard<Content: View>: View {
    @Environment(\.recallPalette) private var palette
    var padding: CGFloat = 18
    var corner: CGFloat = 22
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(palette.outline, lineWidth: 1)
            )
    }
}

// MARK: - Score ring

struct RecallScoreRing: View {
    @Environment(\.recallPalette) private var palette
    let percentage: Int
    var subtitle: String? = nil
    var useLimeAccent: Bool = true
    var onDarkSurface: Bool = false
    var size: CGFloat = 96
    var strokeWidth: CGFloat = 9

    @State private var progress: CGFloat = 0

    var body: some View {
        let arc = useLimeAccent ? palette.lime : palette.primary
        let track = onDarkSurface ? Color.white.opacity(0.24) : palette.subtle
        let textColor = onDarkSurface ? Color.white : palette.ink
        let subColor = onDarkSurface ? Color.white.opacity(0.84) : palette.muted

        ZStack {
            Circle()
                .stroke(track, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
            if progress > 0.005 {
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(arc, style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            VStack(spacing: 0) {
                Text("\(Int((progress * 100).rounded()))%")
                    .font(size >= 120 ? RecallType.displaySmall : RecallType.titleMedium)
                    .foregroundStyle(textColor)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(RecallType.labelSmall)
                        .foregroundStyle(subColor)
                        .lineLimit(1)
                }
            }
        }
        .frame(width: size, height: size)
        .onAppear { animate() }
        .onChange(of: percentage) { _ in animate() }
    }

    private func animate() {
        withAnimation(.spring(response: 0.85, dampingFraction: 0.82)) {
            progress = CGFloat(min(max(percentage, 0), 100)) / 100
        }
    }
}

// MARK: - Circle back button

struct RecallCircleBackButton: View {
    @Environment(\.recallPalette) private var palette
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.left")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(palette.ink)
                .frame(width: 48, height: 48)
                .background(palette.subtle)
                .clipShape(Circle())
        }
        .buttonStyle(RecallPressStyle(pressedScale: 0.92))
        .accessibilityLabel("Back")
    }
}

// MARK: - Step dots

struct RecallStepDots: View {
    @Environment(\.recallPalette) private var palette
    let currentStep: Int
    var totalSteps: Int = 3

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<totalSteps, id: \.self) { i in
                Capsule()
                    .fill(i <= currentStep ? palette.primary : palette.outline)
                    .frame(width: i == currentStep ? 26 : 18, height: 5)
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentStep)
            }
        }
    }
}

// MARK: - Category icon

struct RecallCategoryIcon: View {
    @Environment(\.recallPalette) private var palette
    let title: String
    var size: CGFloat = 48

    private var spec: (bg: Color, tint: Color, icon: String) {
        let lower = title.lowercased()
        if lower.contains("chem") || lower.contains("bio") || lower.contains("كيمياء") {
            return (palette.limeContainer, palette.onLimeContainer, "flask")
        }
        if lower.contains("math") || lower.contains("alg") || lower.contains("calc") || lower.contains("رياض") {
            return (palette.violetSoft, palette.onVioletSoft, "function")
        }
        if lower.contains("phys") || lower.contains("فيزياء") {
            return (palette.violetSoft, palette.onVioletSoft, "bolt")
        }
        if lower.contains("lang") || lower.contains("arab") || lower.contains("دراسات") || lower.contains("english") {
            return (palette.coralContainer, palette.onCoralContainer, "translate")
        }
        if lower.contains("geo") || lower.contains("german") || lower.contains("hist") || lower.contains("world") {
            return (palette.skyContainer, palette.onSkyContainer, "globe")
        }
        if lower.contains("code") || lower.contains("comp") || lower.contains("stat") {
            return (palette.skyContainer, palette.onSkyContainer, "x.squareroot")
        }
        let bucket = Int(title.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7FFFFFFF } % 4)
        switch bucket {
        case 0: return (palette.limeContainer, palette.onLimeContainer, "book.closed")
        case 1: return (palette.violetSoft, palette.onVioletSoft, "bolt")
        case 2: return (palette.skyContainer, palette.onSkyContainer, "globe")
        default: return (palette.coralContainer, palette.onCoralContainer, "translate")
        }
    }

    var body: some View {
        let s = spec
        Image(systemName: s.icon)
            .font(.system(size: size * 0.44, weight: .regular))
            .foregroundStyle(s.tint)
            .frame(width: size, height: size)
            .background(s.bg)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Logo mark

struct RecallLogoMark: View {
    @Environment(\.recallPalette) private var palette
    var size: CGFloat = 48

    var body: some View {
        Image(systemName: "bolt.fill")
            .font(.system(size: size * 0.5, weight: .regular))
            .foregroundStyle(palette.lime)
            .frame(width: size, height: size)
            .background(Color(hex: 0x161510))
            .clipShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
            .accessibilityLabel("Recall logo")
    }
}

// MARK: - Status pill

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
                .font(RecallType.labelSmall)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(background)
        .foregroundStyle(foreground)
        .clipShape(Capsule())
    }
}

// MARK: - Button styles

struct RecallPrimaryButtonStyle: ButtonStyle {
    @Environment(\.recallPalette) private var palette
    var fill: Color? = nil
    var ink: Color = .white
    var height: CGFloat = 52
    var corner: CGFloat = 26

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RecallType.titleMedium)
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity, minHeight: height)
            .padding(.horizontal, 18)
            .background((fill ?? palette.primary).opacity(configuration.isPressed ? 0.88 : 1.0))
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct RecallSecondaryButtonStyle: ButtonStyle {
    @Environment(\.recallPalette) private var palette
    var height: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(RecallType.titleMedium)
            .foregroundStyle(palette.ink)
            .frame(maxWidth: .infinity, minHeight: height)
            .padding(.horizontal, 16)
            .background(palette.subtle.opacity(configuration.isPressed ? 0.7 : 1.0))
            .clipShape(Capsule())
    }
}

// MARK: - Floating pill nav bar (4 tabs)

struct RecallFloatingTabBar: View {
    @Environment(\.recallPalette) private var palette
    let activeTab: PrimaryTab
    let strings: RecallStrings
    var hapticsEnabled: Bool = true
    let onSelect: (PrimaryTab) -> Void

    private struct Dest {
        let tab: PrimaryTab
        let label: String
        let icon: String
        let idleIcon: String
    }

    private var destinations: [Dest] {
        [
            Dest(tab: .library, label: strings.navLibrary, icon: "book.closed.fill", idleIcon: "book.closed"),
            Dest(tab: .importTab, label: strings.navImport, icon: "arrow.down.circle.fill", idleIcon: "arrow.down.circle"),
            Dest(tab: .progress, label: strings.navProgress, icon: "chart.line.uptrend.xyaxis", idleIcon: "chart.line.uptrend.xyaxis"),
            Dest(tab: .settings, label: strings.navSettings, icon: "gearshape.fill", idleIcon: "gearshape"),
        ]
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(destinations, id: \.label) { dest in
                item(dest)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .background(palette.surface.opacity(palette.isTrueBlack ? 0.98 : 0.96))
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .stroke(palette.outline, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(palette.isTrueBlack ? 0 : (palette.isDark ? 0.35 : 0.10)), radius: 10, x: 0, y: 4)
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private func item(_ dest: Dest) -> some View {
        let selected = activeTab == dest.tab
        Button {
            if !selected && hapticsEnabled { RecallHaptics.lightTap(enabled: true) }
            onSelect(dest.tab)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: selected ? dest.icon : dest.idleIcon)
                    .font(.system(size: 19, weight: .regular))
                    .foregroundStyle(selected ? palette.onVioletSoft : palette.muted)
                    .frame(width: 56, height: 32)
                    .background(selected ? palette.violetSoft : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                Text(dest.label)
                    .font(RecallType.labelSmall)
                    .foregroundStyle(selected ? palette.ink : palette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.vertical, 4)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(RecallPressStyle(pressedScale: 0.94))
        .accessibilityLabel(dest.label)
    }
}

// MARK: - Toast

struct ToastBannerView: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(RecallColors.acidLime)
            Text(message)
                .font(RecallType.bodySmall)
                .foregroundStyle(Color.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
        .background(Color(hex: 0x151412).opacity(0.94))
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.22), radius: 12, x: 0, y: 4)
    }
}
