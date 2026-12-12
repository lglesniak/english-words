import Foundation

/// Turns pasted text (one word per line) into words.
///
/// Accepted line formats:
///   word
///   word - translation        (also –, —, =, :)
///   word | transcription | translation | example
///   word<TAB>translation      (cells copied from Excel / Google Sheets)
///   word; translation
///   переклад - word           (Ukrainian first is detected and swapped)
enum ImportParser {
    static func parse(_ text: String, list: String?) -> [Word] {
        var seen = Set<String>()
        var result: [Word] = []
        for line in text.components(separatedBy: .newlines) {
            guard var word = parseLine(line) else { continue }
            word.list = list
            guard seen.insert(word.key).inserted else { continue }
            result.append(word)
        }
        return result
    }

    static func parseLine(_ raw: String) -> Word? {
        var line = raw.trimmingCharacters(in: .whitespaces)
        // Drop list markers like "1.", "2)", "-", "•"
        line = line.replacingOccurrences(of: #"^(\d+[.)]|[-•*–—])\s+"#, with: "", options: .regularExpression)
        line = line.trimmingCharacters(in: .whitespaces)
        guard !line.isEmpty, !line.hasPrefix("#") else { return nil }

        var fields = split(line)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !fields.isEmpty else { return nil }

        // Ukrainian first, English second → swap
        if fields.count >= 2, containsCyrillic(fields[0]), !containsCyrillic(fields[1]) {
            fields.swapAt(0, 1)
        }

        let en = fields[0]
        guard !containsCyrillic(en) else { return nil }

        var ipa: String?
        var uk = ""
        var ex: String?

        switch fields.count {
        case 1:
            break
        case 2:
            if looksLikeIPA(fields[1]) { ipa = fields[1] } else { uk = fields[1] }
        case 3:
            if looksLikeIPA(fields[1]) {
                ipa = fields[1]
                uk = fields[2]
            } else {
                uk = fields[1]
                ex = fields[2]
            }
        default:
            ipa = fields[1]
            uk = fields[2]
            ex = fields[3...].joined(separator: " ")
        }

        return Word(en: en, ipa: ipa.map(OnlineLookup.cleanIPA), uk: uk, ex: ex, list: nil)
    }

    private static func split(_ line: String) -> [String] {
        for separator in ["\t", "|", ";"] where line.contains(separator) {
            return line.components(separatedBy: separator)
        }
        // "word - translation": a hyphen needs spaces around it so "well-known" stays whole
        if let range = line.range(of: #"\s+-\s+|\s*[–—=:]\s*"#, options: .regularExpression) {
            return [String(line[..<range.lowerBound]), String(line[range.upperBound...])]
        }
        if let comma = line.firstIndex(of: ",") {
            return [String(line[..<comma]), String(line[line.index(after: comma)...])]
        }
        return [line]
    }

    private static func containsCyrillic(_ text: String) -> Bool {
        text.range(of: #"\p{Cyrillic}"#, options: .regularExpression) != nil
    }

    private static func looksLikeIPA(_ text: String) -> Bool {
        if text.hasPrefix("/") || text.hasPrefix("[") { return true }
        return text.range(of: "[ˈˌəæʃʒθðŋɪʊɔɑɜʌː]", options: .regularExpression) != nil
    }
}
