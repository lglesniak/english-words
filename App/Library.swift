import SwiftUI
import WidgetKit

/// App-side state over `WordLibrary`; every change is saved and the widget is refreshed.
@MainActor
final class Library: ObservableObject {
    struct LookupProgress: Equatable {
        var done: Int
        var total: Int
    }

    @Published private(set) var custom: [Word]
    @Published private(set) var learned: Set<String>
    @Published var lookupProgress: LookupProgress?

    @Published var theme: AppTheme {
        didSet { WordLibrary.theme = theme; reloadWidgets() }
    }

    @Published var widgetSource: WordSource {
        didSet { WordLibrary.source = widgetSource; reloadWidgets() }
    }

    @Published var skipLearned: Bool {
        didSet { WordLibrary.skipLearned = skipLearned; reloadWidgets() }
    }

    init() {
        custom = WordLibrary.custom()
        learned = WordLibrary.learned()
        theme = WordLibrary.theme
        widgetSource = WordLibrary.source
        skipLearned = WordLibrary.skipLearned
    }

    // MARK: Reading

    func words(for source: WordSource) -> [Word] {
        WordLibrary.merge(custom: custom, source: source)
    }

    var rotationPool: [Word] {
        WordLibrary.rotationPool(custom: custom, learned: learned, source: widgetSource, skipLearned: skipLearned)
    }

    var lists: [String] {
        Array(Set(custom.compactMap(\.list))).sorted()
    }

    func word(forKey key: String) -> Word? {
        let key = Word.makeKey(key)
        return custom.first { $0.key == key } ?? WordLibrary.builtIn.first { $0.key == key }
    }

    func isCustom(_ word: Word) -> Bool {
        custom.contains { $0.key == word.key }
    }

    func isLearned(_ word: Word) -> Bool {
        learned.contains(word.key)
    }

    // MARK: Progress

    func setLearned(_ word: Word, _ value: Bool) {
        if value { learned.insert(word.key) } else { learned.remove(word.key) }
        WordLibrary.saveLearned(learned)
        reloadWidgets()
    }

    func toggleLearned(_ word: Word) {
        setLearned(word, !isLearned(word))
    }

    func resetProgress() {
        learned = []
        WordLibrary.saveLearned(learned)
        reloadWidgets()
    }

    // MARK: Editing custom words

    /// Adds words; an existing word with the same spelling gets the new non-empty fields.
    /// Returns the number of new words.
    @discardableResult
    func add(_ words: [Word]) -> Int {
        var result = custom
        var added = 0
        for word in words {
            if let index = result.firstIndex(where: { $0.key == word.key }) {
                result[index] = Self.merged(result[index], with: word)
            } else {
                result.append(word)
                added += 1
            }
        }
        custom = result
        persist()
        return added
    }

    /// Saves an edited word. `originalKey` is the spelling before editing (nil for a new word).
    func upsert(_ word: Word, replacing originalKey: String?) {
        var result = custom
        let position = originalKey.flatMap { key in result.firstIndex { $0.key == key } }
        result.removeAll { $0.key == word.key || $0.key == originalKey }
        result.insert(word, at: min(position ?? result.count, result.count))
        custom = result
        persist()
    }

    func delete(keys: Set<String>) {
        custom.removeAll { keys.contains($0.key) }
        persist()
    }

    func deleteList(_ name: String) {
        custom.removeAll { $0.list == name }
        persist()
    }

    // MARK: Online lookup

    /// Fills in missing transcription, translation and example for the given custom words.
    func lookUpMissing(keys: [String]) {
        let wanted = Set(keys)
        let targets = custom.filter { word in
            wanted.contains(word.key) && ((word.ipa ?? "").isEmpty || word.uk.isEmpty || (word.ex ?? "").isEmpty)
        }
        guard !targets.isEmpty, lookupProgress == nil else { return }
        lookupProgress = LookupProgress(done: 0, total: targets.count)

        Task {
            for target in targets {
                let found = await OnlineLookup.lookup(target.en, needTranslation: target.uk.isEmpty)
                if let index = custom.firstIndex(where: { $0.key == target.key }) {
                    var word = custom[index]
                    if (word.ipa ?? "").isEmpty { word.ipa = found.ipa }
                    if word.uk.isEmpty { word.uk = found.translation ?? "" }
                    if (word.ex ?? "").isEmpty { word.ex = found.example }
                    custom[index] = word
                }
                lookupProgress?.done += 1
            }
            persist()
            lookupProgress = nil
        }
    }

    // MARK: Private

    private static func merged(_ old: Word, with new: Word) -> Word {
        Word(
            en: new.en,
            ipa: (new.ipa ?? "").isEmpty ? old.ipa : new.ipa,
            uk: new.uk.isEmpty ? old.uk : new.uk,
            ex: (new.ex ?? "").isEmpty ? old.ex : new.ex,
            list: new.list ?? old.list
        )
    }

    private func persist() {
        WordLibrary.saveCustom(custom)
        reloadWidgets()
    }

    private func reloadWidgets() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
