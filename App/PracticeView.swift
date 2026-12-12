import SwiftUI

/// Flashcards: tap to reveal, then "Know it" / "Still learning".
struct PracticeView: View {
    @EnvironmentObject private var library: Library
    @State private var source: WordSource = .all
    @State private var reverse = false
    @State private var deck: [Word] = []
    @State private var revealed = false
    @State private var sessionKnown = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Picker("Набір", selection: $source) {
                    ForEach(WordSource.allCases) { Text($0.shortTitle).tag($0) }
                }
                .pickerStyle(.segmented)

                Picker("Напрямок", selection: $reverse) {
                    Text("EN → UA").tag(false)
                    Text("UA → EN").tag(true)
                }
                .pickerStyle(.segmented)

                if let word = deck.first {
                    Button {
                        withAnimation(.spring(duration: 0.35)) { revealed.toggle() }
                    } label: {
                        flashcard(word)
                    }
                    .buttonStyle(.plain)

                    if revealed {
                        HStack(spacing: 12) {
                            Button {
                                next(known: false)
                            } label: {
                                Label("Ще вчу", systemImage: "arrow.uturn.backward").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.large)

                            Button {
                                next(known: true)
                            } label: {
                                Label("Знаю", systemImage: "checkmark").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                        }
                        SpeakButton(text: word.en)
                    } else {
                        Text("Торкнись картки, щоб побачити відповідь")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    Text("Залишилось: \(deck.count) · знаю: \(sessionKnown)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    ContentUnavailableView {
                        Label("Все пройдено!", systemImage: "checkmark.seal")
                    } description: {
                        Text("Нових слів у цьому наборі немає.")
                    } actions: {
                        Button("Повторити вивчені") { newDeck(includeLearned: true) }
                            .buttonStyle(.borderedProminent)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding()
            .navigationTitle("Тренування")
            .onAppear { if deck.isEmpty { newDeck(includeLearned: false) } }
            .onChange(of: source) { newDeck(includeLearned: false) }
            .onChange(of: reverse) { newDeck(includeLearned: false) }
        }
    }

    @ViewBuilder
    private func flashcard(_ word: Word) -> some View {
        let theme = library.theme
        VStack(spacing: 12) {
            Text(reverse ? word.uk : word.en)
                .font(.system(size: 38, weight: .bold, design: .rounded))
                .foregroundStyle(theme.highlight)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.5)
            if !reverse, !word.transcription.isEmpty {
                Text(word.transcription).font(.title3).opacity(0.8)
            }
            if revealed {
                Divider().overlay(theme.text.opacity(0.4))
                Text(reverse ? word.en : (word.uk.isEmpty ? "—" : word.uk))
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                if reverse, !word.transcription.isEmpty {
                    Text(word.transcription).font(.title3).opacity(0.8)
                }
                if let example = word.ex, !example.isEmpty {
                    Text(example).font(.callout).italic().opacity(0.85).multilineTextAlignment(.center)
                }
            }
        }
        .foregroundStyle(theme.text)
        .padding(28)
        .frame(maxWidth: .infinity, minHeight: 280)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(theme.background))
        .contentShape(Rectangle())
    }

    private func next(known: Bool) {
        guard !deck.isEmpty else { return }
        let word = deck.removeFirst()
        if known {
            library.setLearned(word, true)
            sessionKnown += 1
        } else {
            // Show it again a few cards later
            deck.insert(word, at: min(deck.count, 4))
        }
        revealed = false
    }

    private func newDeck(includeLearned: Bool) {
        var words = library.words(for: source)
        if reverse { words = words.filter { !$0.uk.isEmpty } }
        if !includeLearned { words = words.filter { !library.isLearned($0) } }
        // Fresh custom words first, then the rest
        let custom = words.filter { library.isCustom($0) }.shuffled()
        let others = words.filter { !library.isCustom($0) }.shuffled()
        deck = Array((custom + others).prefix(20))
        revealed = false
        sessionKnown = 0
    }
}
