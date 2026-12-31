import SwiftUI
import UIKit

/// Thin wrapper so screens can hand a generated file to the iOS share sheet.
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Row used across Settings and the language picker (mirrors Android SwitchRow).
struct RecallSwitchRow: View {
    @Environment(\.recallPalette) private var palette
    let icon: String
    let iconBg: Color
    let iconTint: Color
    let title: String
    let subtitle: String
    let isOn: Bool
    let onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .regular))
                .foregroundStyle(iconTint)
                .frame(width: 40, height: 40)
                .background(iconBg)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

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

            Toggle("", isOn: Binding(get: { isOn }, set: { onToggle($0) }))
                .labelsHidden()
                .tint(palette.primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .onTapGesture { onToggle(!isOn) }
    }
}

struct RecallSettingsDivider: View {
    @Environment(\.recallPalette) private var palette
    var body: some View {
        Rectangle()
            .fill(palette.outline)
            .frame(height: 1)
    }
}
