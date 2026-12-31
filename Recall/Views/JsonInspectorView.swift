import SwiftUI
import UIKit

struct JsonInspectorView: View {
    @EnvironmentObject private var store: RecallStore
    @Environment(\.recallPalette) private var palette

    var body: some View {
        let result = store.activeResult
        let jsonText = result?.formattedJson ?? "{}"
        let lines = jsonText.components(separatedBy: .newlines)

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                RecallCircleBackButton { store.pop() }
                VStack(alignment: .leading, spacing: 2) {
                    Text(result?.suggestedFileName ?? "exam.json")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(Color.white)
                        .lineLimit(1)
                    Text("\(lines.count) lines")
                        .font(.caption)
                        .foregroundStyle(RecallColors.jsonPunct)
                }
                Spacer()
                Button {
                    UIPasteboard.general.string = jsonText
                    store.showToast("JSON copied")
                } label: {
                    Image(systemName: "doc.on.doc")
                        .foregroundStyle(RecallColors.acidLime)
                        .frame(width: 44, height: 44)
                        .background(Color.white.opacity(0.08))
                        .clipShape(Circle())
                }
                .frame(minWidth: 48, minHeight: 48)
                .accessibilityLabel("Copy JSON")

                if let result, let url = store.exportJsonUrl(for: result) {
                    ShareLink(item: url) {
                        Image(systemName: "square.and.arrow.up")
                            .foregroundStyle(Color.white)
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Circle())
                    }
                    .frame(minWidth: 48, minHeight: 48)
                    .accessibilityLabel("Share JSON")
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(RecallColors.jsonBg)

            ScrollView([.vertical, .horizontal]) {
                LazyVStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(idx + 1)")
                                .font(.system(.caption2, design: .monospaced))
                                .foregroundStyle(RecallColors.jsonLineNo)
                                .frame(width: 34, alignment: .trailing)
                            Text(highlightedLine(line))
                                .font(.system(.caption, design: .monospaced))
                        }
                    }
                }
                .padding(14)
            }
            .background(RecallColors.jsonBg)
        }
        .background(RecallColors.jsonBg.ignoresSafeArea())
        .navigationBarHidden(true)
    }

    private func highlightedLine(_ line: String) -> AttributedString {
        var attr = AttributedString(line)
        attr.foregroundColor = RecallColors.jsonString
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if let colon = line.range(of: "\":") {
            let keyEnd = line.index(after: colon.lowerBound)
            if let attrRange = Range(line.startIndex..<keyEnd, in: attr) {
                attr[attrRange].foregroundColor = RecallColors.jsonKey
            }
        } else if trimmed == "{" || trimmed == "}" || trimmed == "[" || trimmed == "]" || trimmed == "}," || trimmed == "]," {
            attr.foregroundColor = RecallColors.jsonPunct
        }
        if trimmed.hasSuffix(": true") || trimmed.hasSuffix(": true,") ||
            trimmed.hasSuffix(": false") || trimmed.hasSuffix(": false,") ||
            trimmed.hasSuffix(": null") || trimmed.hasSuffix(": null,") {
            if let colon = line.range(of: ":") {
                if let attrRange = Range(colon.upperBound..<line.endIndex, in: attr) {
                    attr[attrRange].foregroundColor = RecallColors.jsonBoolNull
                }
            }
        }
        return attr
    }
}
