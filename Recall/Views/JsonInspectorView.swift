import SwiftUI

struct JsonInspectorView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette
    @State private var showRaw = true
    @State private var shareURL: URL? = nil

    var body: some View {
        guard let result = store.activeResult else { return AnyView(EmptyView()) }
        let json = result.formattedJson
        let bytes = json.utf8.count
        let sizeLabel = bytes < 1024 ? "\(bytes) B" : "\(bytes / 1024) KB"

        return AnyView(
            VStack(spacing: 0) {
                HStack {
                    RecallCircleBackButton { store.pop() }
                    Spacer()
                    Text("{ } exam.json")
                        .font(RecallType.titleMedium)
                        .foregroundStyle(palette.ink)
                    Spacer()
                    Button {
                        if let url = store.exportJsonUrl(for: result) { shareURL = url }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 18, weight: .regular))
                            .foregroundStyle(palette.ink)
                            .frame(width: 48, height: 48)
                            .background(palette.subtle)
                            .clipShape(Circle())
                    }
                    .buttonStyle(RecallPressStyle(pressedScale: 0.92))
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            HStack(spacing: 4) {
                                Image(systemName: "wifi.slash")
                                    .font(.system(size: 11, weight: .regular))
                                Text("on this phone")
                                    .font(RecallType.labelSmall)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(palette.subtle)
                            .foregroundStyle(palette.ink)
                            .clipShape(Capsule())

                            Text(sizeLabel)
                                .font(RecallType.labelSmall)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(palette.subtle)
                                .foregroundStyle(palette.ink)
                                .clipShape(Capsule())

                            Text("\(result.payload.totalQuestions) questions")
                                .font(RecallType.labelSmall)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(palette.limeContainer)
                                .foregroundStyle(palette.onLimeContainer)
                                .clipShape(Capsule())
                        }

                        HStack(spacing: 0) {
                            segment("Fields", selected: !showRaw) { showRaw = false }
                            segment("Raw", selected: showRaw) { showRaw = true }
                        }

                        if showRaw {
                            jsonViewer(result)
                        }

                        VStack(spacing: 0) {
                            fieldRow("title", result.payload.title)
                            hairline()
                            fieldRow("questions", "\(result.payload.totalQuestions) items")
                            hairline()
                            fieldRow(
                                "answers",
                                "\(result.payload.answersFound) saved · \(max(0, result.payload.totalQuestions - result.payload.answersFound)) missing"
                            )
                            hairline()
                            fieldRow("source", String(result.payload.sourceUrl.prefix(36)))
                        }
                        .background(palette.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(palette.outline, lineWidth: 1)
                        )
                    }
                    .padding(.vertical, 12)
                }

                HStack(spacing: 10) {
                    Button {
                        store.push(.reviewAnswers)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "pencil")
                                .font(.system(size: 15, weight: .regular))
                            Text("Edit fields")
                                .font(RecallType.titleSmall)
                        }
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .foregroundStyle(palette.ink)
                        .overlay(Capsule().stroke(palette.outline, lineWidth: 1))
                    }
                    .buttonStyle(RecallPressStyle())

                    Button {
                        if store.editingExamId != nil {
                            store.popToRoot()
                        } else {
                            store.saveStructureOnlyAndReview()
                            store.popToRoot()
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text("Use this exam")
                                .font(RecallType.titleMedium)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 15, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .foregroundStyle(Color.white)
                        .background(palette.primary)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(RecallPressStyle())
                }
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 680)
            .frame(maxWidth: .infinity)
            .background(palette.background.ignoresSafeArea())
            .sheet(item: Binding(
                get: { shareURL.map(ShareItem.init) },
                set: { if $0 == nil { shareURL = nil } }
            )) { item in
                ShareSheet(items: [item.url])
            }
        )
    }

    private func segment(_ label: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(RecallType.labelLarge)
                .frame(maxWidth: .infinity, minHeight: 42)
                .foregroundStyle(selected ? Color.white : palette.ink)
                .background(selected ? palette.primary : Color.clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.outline, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func jsonViewer(_ result: ExtractedFormResult) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(result.suggestedFileName)
                    .font(RecallType.labelMedium)
                    .foregroundStyle(RecallColors.jsonLineNo)
                Spacer()
                Button {
                    UIPasteboard.general.string = result.formattedJson
                    store.showToast("JSON copied to clipboard")
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 12, weight: .regular))
                        Text("Copy")
                            .font(RecallType.labelSmall)
                    }
                    .foregroundStyle(RecallColors.jsonKey)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            ScrollView([.horizontal, .vertical]) {
                Text(result.formattedJson)
                    .font(RecallType.mono(11))
                    .foregroundStyle(RecallColors.jsonString)
                    .textSelection(.enabled)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: 320)
        }
        .background(RecallColors.jsonBg)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func fieldRow(_ key: String, _ value: String) -> some View {
        HStack(spacing: 16) {
            Text(key)
                .font(RecallType.labelLarge)
                .foregroundStyle(palette.primary)
                .frame(width: 88, alignment: .leading)
            Text(value)
                .font(RecallType.bodyMedium)
                .foregroundStyle(palette.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func hairline() -> some View {
        Rectangle()
            .fill(palette.outline)
            .frame(height: 1)
    }
}
