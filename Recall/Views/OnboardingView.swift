import SwiftUI
import UniformTypeIdentifiers

struct OnboardingView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showJsonImporter = false

    var body: some View {
        let s = store.strings

        ZStack(alignment: .topTrailing) {
            palette.background.ignoresSafeArea()

            // Ambient iris orb from page 2 of the Recall PDF.
            GeometryReader { geo in
                let radius = geo.size.width * 0.68
                RadialGradient(
                    colors: [
                        palette.heroStart.opacity(0.85),
                        palette.heroEnd.opacity(0.35),
                        Color.clear
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: radius
                )
                .frame(width: radius * 2, height: radius * 2)
                .position(x: geo.size.width * 0.92, y: geo.size.height * 0.06)
            }
            .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                Spacer().frame(height: 16)

                VStack(alignment: .leading, spacing: 22) {
                    HStack(spacing: 12) {
                        RecallLogoMark(size: 52)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Recall")
                                .font(RecallType.titleLarge)
                                .foregroundStyle(palette.ink)
                            Text(s.appSubtitle)
                                .font(RecallType.bodySmall)
                                .foregroundStyle(palette.muted)
                        }
                    }

                    VStack(alignment: .leading, spacing: 0) {
                        Text(s.onboardingHeadline1)
                            .foregroundStyle(palette.ink)
                        Text(s.onboardingHeadline2)
                            .foregroundStyle(palette.ink)
                        Text(s.onboardingHeadline3)
                            .foregroundStyle(palette.primary)
                    }
                    .font(RecallType.space(44))
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)

                    Text(s.onboardingBody)
                        .font(RecallType.bodyLarge)
                        .foregroundStyle(palette.muted)
                        .fixedSize(horizontal: false, vertical: true)

                    FlowRow(spacing: 8) {
                        featurePill("wifi.slash", s.chipOffline)
                        featurePill("iphone.radiowaves.left.and.right", s.chipHaptics)
                        featurePill("clock.arrow.circlepath", s.chipRetries)
                    }
                }

                Spacer(minLength: 24)

                VStack(spacing: 12) {
                    Button {
                        store.completeOnboarding()
                        store.startGoogleFormImport()
                    } label: {
                        HStack(spacing: 8) {
                            Text(s.btnImportForm)
                                .font(RecallType.titleMedium)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 17, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .foregroundStyle(Color.white)
                        .background(palette.primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())

                    Button {
                        store.completeOnboarding()
                        showJsonImporter = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "curlybraces")
                                .font(.system(size: 16, weight: .regular))
                            Text(s.btnAlreadyHaveJson.replacingOccurrences(of: "{ } ", with: ""))
                                .font(RecallType.titleMedium)
                        }
                        .frame(maxWidth: .infinity, minHeight: 56)
                        .foregroundStyle(palette.ink)
                        .overlay(
                            Capsule().stroke(palette.outline, lineWidth: 1.2)
                        )
                    }
                    .buttonStyle(RecallPressStyle())

                    HStack(spacing: 8) {
                        Image(systemName: "lock")
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(palette.muted)
                        Text(s.onboardingFootnote)
                            .font(RecallType.bodySmall)
                            .foregroundStyle(palette.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 32)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
        }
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

    private func featurePill(_ icon: String, _ label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .regular))
            Text(label)
                .font(RecallType.labelMedium)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(palette.violetSoft)
        .foregroundStyle(palette.onVioletSoft)
        .clipShape(Capsule())
    }
}

/// Wrapping row that behaves like Compose's FlowRow.
struct FlowRow: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for sv in subviews {
            let size = sv.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(widest, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for sv in subviews {
            let size = sv.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            sv.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
