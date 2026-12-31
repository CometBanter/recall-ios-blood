import SwiftUI
import UniformTypeIdentifiers

struct OnboardingView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showJsonImporter = false

    var body: some View {
        let s = store.strings
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(LinearGradient(
                                colors: [palette.heroStart, palette.heroEnd],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 48, height: 48)
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(RecallColors.acidLime)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Recall")
                            .font(.title3.weight(.black))
                            .foregroundStyle(palette.ink)
                        Text(s.appSubtitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.muted)
                    }
                }
                .padding(.top, 20)

                RecallHeroCard {
                    VStack(alignment: .leading, spacing: 14) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(s.onboardingHeadline1)
                                .foregroundStyle(.white)
                            Text(s.onboardingHeadline2)
                                .foregroundStyle(RecallColors.acidLime)
                            Text(s.onboardingHeadline3)
                                .foregroundStyle(.white.opacity(0.92))
                        }
                        .font(.system(size: 38, weight: .black, design: .rounded))

                        Text(s.onboardingBody)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.88))
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 8) {
                            featurePill(s.chipOffline, icon: "wifi.slash")
                            featurePill(s.chipHaptics, icon: "iphone.radiowaves.left.and.right")
                            featurePill(s.chipRetries, icon: "arrow.triangle.2.circlepath")
                        }
                        .padding(.top, 4)
                    }
                }

                VStack(spacing: 12) {
                    Button {
                        store.completeOnboarding()
                        store.switchTab(.importTab)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.down.doc.fill")
                            Text(s.btnImportForm)
                        }
                    }
                    .buttonStyle(RecallPrimaryButtonStyle())

                    Button {
                        showJsonImporter = true
                    } label: {
                        Text(s.btnAlreadyHaveJson)
                    }
                    .buttonStyle(RecallSecondaryButtonStyle())

                    Text(s.onboardingFootnote)
                        .font(.caption)
                        .foregroundStyle(palette.muted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)
                }
            }
            .padding(20)
            .frame(maxWidth: 620)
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

    private func featurePill(_ text: String, icon: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .bold))
            Text(text)
                .font(.caption2.weight(.bold))
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.white.opacity(0.16))
        .foregroundStyle(.white)
        .clipShape(Capsule())
    }
}
