import Foundation

/// Bridge to Recall's Blood core: the question parser and quiz grader compiled
/// from Blood into a static library that is linked into this app.
enum BloodCore {
#if targetEnvironment(simulator)
    // The Blood static library is built for device arm64 only. Simulator builds
    // (used for the CI screenshots) fall back to the Swift parser, which the Blood
    // core mirrors and which the Blood test suite checks against.
    static func parseBlocks(_ text: String) -> String? { nil }
    static func grade(_ text: String) -> String? { nil }
    static func version() -> String? { nil }
#else

    private static let capacity = 65536

    private static func enterThreadOnce() {
        let key = "blood.thread.entered"
        let dict = Thread.current.threadDictionary
        if dict[key] == nil {
            blood_thread_enter()
            dict[key] = true
        }
    }

    private static func call(_ op: Int32, _ input: String) -> String? {
        enterThreadOnce()
        var out = [UInt8](repeating: 0, count: capacity)
        let bytes = Array(input.utf8)
        let written: Int64 = bytes.withUnsafeBufferPointer { inBuf -> Int64 in
            out.withUnsafeMutableBufferPointer { outBuf -> Int64 in
                switch op {
                case 0:
                    return recall_parse_blocks(inBuf.baseAddress, inBuf.count,
                                               outBuf.baseAddress, outBuf.count)
                case 1:
                    return recall_grade(inBuf.baseAddress, inBuf.count,
                                        outBuf.baseAddress, outBuf.count)
                default:
                    return recall_version(outBuf.baseAddress, outBuf.count)
                }
            }
        }
        if written < 0 { return nil }
        if written == 0 { return nil }
        let slice = out.prefix(Int(written))
        return String(decoding: slice, as: UTF8.self)
    }

    static func parseBlocks(_ text: String) -> String? { call(0, text) }

    static func grade(_ text: String) -> String? { call(1, text) }

    static func version() -> String? { call(2, "") }
#endif
}
