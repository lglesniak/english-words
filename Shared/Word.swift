import Foundation

struct Word: Codable, Identifiable, Hashable {
    var en: String
    var ipa: String?
    var uk: String
    var ex: String?
    /// Name of the user's list (e.g. "Lesson 5"); nil for built-in words.
    var list: String?

    var id: String { key }
    var key: String { Word.makeKey(en) }

    var transcription: String {
        guard let ipa, !ipa.isEmpty else { return "" }
        return "/\(ipa)/"
    }

    static func makeKey(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static let sample = Word(en: "achieve", ipa: "əˈtʃiːv", uk: "досягати", ex: "She achieved her goal.")
}

/// SplitMix64, used for a stable shuffle that is identical in the app and the widget.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
