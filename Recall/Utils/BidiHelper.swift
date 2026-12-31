import SwiftUI

enum BidiHelper {
    static func isRtlScalar(_ scalar: UnicodeScalar) -> Bool {
        let code = scalar.value
        return (0x0590...0x05FF).contains(code) || // Hebrew
               (0x0600...0x06FF).contains(code) || // Arabic
               (0x0750...0x077F).contains(code) || // Arabic Supplement
               (0x08A0...0x08FF).contains(code) || // Arabic Extended-A
               (0xFB50...0xFDFF).contains(code) || // Arabic Presentation Forms-A
               (0xFE70...0xFEFF).contains(code)    // Arabic Presentation Forms-B
    }

    static func isRtlText(_ text: String) -> Bool {
        var rtlCount = 0
        var ltrCount = 0
        var firstStrongRtl: Bool? = nil

        for scalar in text.unicodeScalars {
            if isRtlScalar(scalar) {
                rtlCount += 1
                if firstStrongRtl == nil { firstStrongRtl = true }
            } else if (0x41...0x5A).contains(scalar.value) || (0x61...0x7A).contains(scalar.value) {
                ltrCount += 1
                if firstStrongRtl == nil { firstStrongRtl = false }
            }
        }
        if rtlCount == 0 { return false }
        if ltrCount == 0 { return true }
        if rtlCount >= ltrCount { return true }
        return firstStrongRtl ?? false
    }

    static func directionFor(_ text: String) -> LayoutDirection {
        isRtlText(text) ? .rightToLeft : .leftToRight
    }

    static func arabicChoiceLetter(_ index: Int) -> String {
        let letters = ["أ", "ب", "ج", "د", "هـ", "و", "ز", "ح"]
        if index >= 0 && index < letters.count { return letters[index] }
        let scalar = UnicodeScalar(0x41 + (index % 26)) ?? "A"
        return String(scalar)
    }

    static func normalizeArabicDigits(_ input: String) -> String {
        var result = ""
        result.reserveCapacity(input.count)
        for ch in input {
            switch ch {
            case "٠", "۰": result.append("0")
            case "١", "۱": result.append("1")
            case "٢", "۲": result.append("2")
            case "٣", "۳": result.append("3")
            case "٤", "۴": result.append("4")
            case "٥", "۵": result.append("5")
            case "٦", "۶": result.append("6")
            case "٧", "۷": result.append("7")
            case "٨", "۸": result.append("8")
            case "٩", "۹": result.append("9")
            default: result.append(ch)
            }
        }
        return result
    }
}

/// Renders text with automatic per-element RTL/LTR alignment so Arabic exam questions
/// always format right-to-left even when the app chrome is in English.
struct BidiText: View {
    let text: String
    var font: Font = .body
    var weight: Font.Weight? = nil
    var color: Color? = nil
    var lineLimit: Int? = nil

    var body: some View {
        let isRtl = BidiHelper.isRtlText(text)
        Text(text)
            .font(font)
            .fontWeight(weight)
            .foregroundStyle(color ?? .primary)
            .lineLimit(lineLimit)
            .multilineTextAlignment(isRtl ? .trailing : .leading)
            .environment(\.layoutDirection, isRtl ? .rightToLeft : .leftToRight)
            .frame(maxWidth: .infinity, alignment: isRtl ? .trailing : .leading)
    }
}
