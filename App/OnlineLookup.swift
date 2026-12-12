import Foundation

/// Free services without API keys:
/// - dictionaryapi.dev for transcription and an example sentence
/// - MyMemory for an English → Ukrainian translation
enum OnlineLookup {
    struct Result {
        var ipa: String?
        var example: String?
        var translation: String?
    }

    static func lookup(_ word: String, needTranslation: Bool) async -> Result {
        let text = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return Result() }
        async let dictionary = dictionaryEntry(text)
        async let translation: String? = needTranslation ? translate(text) : nil
        let (ipa, example) = await dictionary
        return Result(ipa: ipa, example: example, translation: await translation)
    }

    // MARK: dictionaryapi.dev

    private struct Entry: Decodable {
        let phonetic: String?
        let phonetics: [Phonetic]?
        let meanings: [Meaning]?
    }

    private struct Phonetic: Decodable { let text: String? }
    private struct Meaning: Decodable { let definitions: [Definition]? }
    private struct Definition: Decodable { let example: String? }

    private static func dictionaryEntry(_ word: String) async -> (String?, String?) {
        guard let encoded = word.lowercased().addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "https://api.dictionaryapi.dev/api/v2/entries/en/\(encoded)"),
              let data = await fetch(url),
              let entries = try? JSONDecoder().decode([Entry].self, from: data) else {
            return (nil, nil)
        }
        let mainIPA = entries.compactMap(\.phonetic).first(where: { !$0.isEmpty })
        let otherIPA = entries.flatMap { $0.phonetics ?? [] }.compactMap(\.text).first(where: { !$0.isEmpty })
        let ipa = mainIPA ?? otherIPA
        let example = entries
            .flatMap { $0.meanings ?? [] }
            .flatMap { $0.definitions ?? [] }
            .compactMap(\.example)
            .first
        return (ipa.map(cleanIPA), example)
    }

    static func cleanIPA(_ value: String) -> String {
        value.trimmingCharacters(in: CharacterSet(charactersIn: "/[] ").union(.whitespacesAndNewlines))
    }

    // MARK: MyMemory

    private struct TranslationResponse: Decodable {
        struct DataPart: Decodable { let translatedText: String? }
        let responseData: DataPart?
        let responseStatus: Int?
    }

    private static func translate(_ text: String) async -> String? {
        var components = URLComponents(string: "https://api.mymemory.translated.net/get")
        components?.queryItems = [
            URLQueryItem(name: "q", value: text),
            URLQueryItem(name: "langpair", value: "en|uk"),
        ]
        guard let url = components?.url,
              let data = await fetch(url),
              let response = try? JSONDecoder().decode(TranslationResponse.self, from: data),
              response.responseStatus == 200,
              let translated = response.responseData?.translatedText?.trimmingCharacters(in: .whitespacesAndNewlines),
              !translated.isEmpty,
              translated.lowercased() != text.lowercased(),
              !translated.uppercased().contains("MYMEMORY") else {
            return nil
        }
        return translated
    }

    private static func fetch(_ url: URL) async -> Data? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        guard let result = try? await URLSession.shared.data(for: request),
              (result.1 as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return result.0
    }
}
