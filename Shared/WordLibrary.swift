import Foundation

enum WordSource: String, CaseIterable, Identifiable {
    case all, custom, builtIn

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Усі слова"
        case .custom: return "Мої слова"
        case .builtIn: return "Базовий набір"
        }
    }

    var shortTitle: String {
        switch self {
        case .all: return "Усі"
        case .custom: return "Мої"
        case .builtIn: return "Базові"
        }
    }
}

/// Storage shared by the app and the widget through the App Group.
/// Falls back to the target's own defaults if the App Group is unavailable.
enum WordLibrary {
    private enum Keys {
        static let custom = "customWords"
        static let learned = "learnedWords"
        static let source = "widgetSource"
        static let skipLearned = "skipLearned"
        static let theme = "theme"
        static let widgetOffset = "widgetOffset"
    }

    static let appGroupID: String? = {
        guard let id = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String,
              !id.isEmpty, !id.contains("$(") else { return nil }
        return id
    }()

    static let defaults: UserDefaults = {
        if let id = appGroupID, let shared = UserDefaults(suiteName: id) { return shared }
        return .standard
    }()

    // MARK: Words

    static let builtIn: [Word] = {
        guard let url = Bundle.main.url(forResource: "words", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let words = try? JSONDecoder().decode([Word].self, from: data) else {
            return [.sample]
        }
        return words
    }()

    static func custom() -> [Word] {
        guard let data = defaults.data(forKey: Keys.custom),
              let words = try? JSONDecoder().decode([Word].self, from: data) else { return [] }
        return words
    }

    static func saveCustom(_ words: [Word]) {
        defaults.set(try? JSONEncoder().encode(words), forKey: Keys.custom)
    }

    /// Custom words first; a custom word replaces a built-in one with the same spelling.
    static func merge(custom: [Word], source: WordSource) -> [Word] {
        switch source {
        case .custom:
            return custom
        case .builtIn:
            return builtIn
        case .all:
            let keys = Set(custom.map(\.key))
            return custom + builtIn.filter { !keys.contains($0.key) }
        }
    }

    // MARK: Progress and settings

    static func learned() -> Set<String> {
        Set(defaults.stringArray(forKey: Keys.learned) ?? [])
    }

    static func saveLearned(_ keys: Set<String>) {
        defaults.set(Array(keys), forKey: Keys.learned)
    }

    static var source: WordSource {
        get { WordSource(rawValue: defaults.string(forKey: Keys.source) ?? "") ?? .all }
        set { defaults.set(newValue.rawValue, forKey: Keys.source) }
    }

    static var skipLearned: Bool {
        get { defaults.object(forKey: Keys.skipLearned) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.skipLearned) }
    }

    static var theme: AppTheme {
        get { AppTheme(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .lavender }
        set { defaults.set(newValue.rawValue, forKey: Keys.theme) }
    }

    static var widgetOffset: Int {
        get { defaults.integer(forKey: Keys.widgetOffset) }
        set { defaults.set(newValue, forKey: Keys.widgetOffset) }
    }

    // MARK: Rotation

    /// Words the widget and the "Word" screen rotate through, in a stable shuffled order.
    static func rotationPool(custom: [Word], learned: Set<String>, source: WordSource, skipLearned: Bool) -> [Word] {
        var base = merge(custom: custom, source: source)
        if base.isEmpty { base = builtIn }
        var pool = base
        if skipLearned {
            let notLearned = base.filter { !learned.contains($0.key) }
            if !notLearned.isEmpty { pool = notLearned }
        }
        var rng = SeededGenerator(seed: 20_261_212)
        return pool.shuffled(using: &rng)
    }

    static func rotationPool() -> [Word] {
        rotationPool(custom: custom(), learned: learned(), source: source, skipLearned: skipLearned)
    }

    /// Number of the time slot that contains `date`, counted in local time.
    static func slot(at date: Date, intervalMinutes: Int) -> Int {
        let local = date.timeIntervalSince1970 + Double(TimeZone.current.secondsFromGMT(for: date))
        return Int(floor(local / Double(intervalMinutes * 60)))
    }

    static func slotStart(_ slot: Int, intervalMinutes: Int) -> Date {
        let local = Double(slot) * Double(intervalMinutes * 60)
        let approx = Date(timeIntervalSince1970: local)
        return Date(timeIntervalSince1970: local - Double(TimeZone.current.secondsFromGMT(for: approx)))
    }

    static func element(_ words: [Word], at position: Int) -> Word {
        guard !words.isEmpty else { return .sample }
        let count = words.count
        return words[((position % count) + count) % count]
    }
}
