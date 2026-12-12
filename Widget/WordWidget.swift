import AppIntents
import SwiftUI
import WidgetKit

// MARK: - Configuration

enum RotationInterval: String, AppEnum {
    case min15, min30, hour1, hour3, day1

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Інтервал"
    static var caseDisplayRepresentations: [RotationInterval: DisplayRepresentation] = [
        .min15: "Кожні 15 хв",
        .min30: "Кожні 30 хв",
        .hour1: "Щогодини",
        .hour3: "Кожні 3 години",
        .day1: "Раз на день",
    ]

    var minutes: Int {
        switch self {
        case .min15: return 15
        case .min30: return 30
        case .hour1: return 60
        case .hour3: return 180
        case .day1: return 1440
        }
    }
}

struct WordWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Англійське слово"
    static var description = IntentDescription("Як часто змінювати слово і що показувати.")

    @Parameter(title: "Змінювати слово", default: .hour1)
    var interval: RotationInterval

    @Parameter(title: "Показувати переклад", default: true)
    var showTranslation: Bool
}

/// "Next word" button on home screen widgets.
struct NextWordIntent: AppIntent {
    static var title: LocalizedStringResource = "Наступне слово"

    func perform() async throws -> some IntentResult {
        WordLibrary.widgetOffset += 1
        return .result()
    }
}

// MARK: - Timeline

struct WordEntry: TimelineEntry {
    let date: Date
    let word: Word
    let showTranslation: Bool
    let theme: AppTheme
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> WordEntry {
        WordEntry(date: .now, word: .sample, showTranslation: true, theme: WordLibrary.theme)
    }

    func snapshot(for configuration: WordWidgetIntent, in context: Context) async -> WordEntry {
        entries(for: configuration, count: 1).first ?? placeholder(in: context)
    }

    func timeline(for configuration: WordWidgetIntent, in context: Context) async -> Timeline<WordEntry> {
        Timeline(entries: entries(for: configuration, count: 24), policy: .atEnd)
    }

    private func entries(for configuration: WordWidgetIntent, count: Int) -> [WordEntry] {
        let minutes = configuration.interval.minutes
        let pool = WordLibrary.rotationPool()
        let theme = WordLibrary.theme
        let offset = WordLibrary.widgetOffset
        let current = WordLibrary.slot(at: .now, intervalMinutes: minutes)
        return (0..<count).map { step in
            let slot = current + step
            return WordEntry(
                date: step == 0 ? .now : WordLibrary.slotStart(slot, intervalMinutes: minutes),
                word: WordLibrary.element(pool, at: slot + offset),
                showTranslation: configuration.showTranslation,
                theme: theme
            )
        }
    }
}

// MARK: - Views

struct WordWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: WordEntry

    private var word: Word { entry.word }
    private var theme: AppTheme { entry.theme }

    var body: some View {
        content
            .containerBackground(for: .widget) { theme.background }
            .widgetURL(deepLink)
    }

    private var deepLink: URL? {
        var components = URLComponents()
        components.scheme = "englishwords"
        components.host = "word"
        components.queryItems = [URLQueryItem(name: "en", value: word.en)]
        return components.url
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryInline:
            Text(entry.showTranslation && !word.uk.isEmpty ? "\(word.en) — \(word.uk)" : "\(word.en) \(word.transcription)")

        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Text(word.en)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.4)
                    .padding(4)
                    .widgetAccentable()
            }

        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text(word.en)
                    .font(.headline)
                    .widgetAccentable()
                if !word.transcription.isEmpty {
                    Text(word.transcription)
                        .font(.caption)
                }
                if entry.showTranslation {
                    Text(word.uk)
                        .font(.caption)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, alignment: .leading)

        case .systemMedium:
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(word.en)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.highlight)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text(word.transcription)
                        .font(.subheadline)
                        .opacity(0.8)
                    if entry.showTranslation {
                        Text(word.uk)
                            .font(.headline)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    if let example = word.ex, !example.isEmpty {
                        Text(example)
                            .font(.caption)
                            .italic()
                            .opacity(0.8)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 0)
                nextButton
            }
            .foregroundStyle(theme.text)

        default:
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Spacer()
                    nextButton
                }
                Spacer(minLength: 0)
                Text(word.en)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.highlight)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
                if !word.transcription.isEmpty {
                    Text(word.transcription)
                        .font(.caption)
                        .opacity(0.8)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                if entry.showTranslation {
                    Text(word.uk)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(theme.text)
        }
    }

    private var nextButton: some View {
        Button(intent: NextWordIntent()) {
            Image(systemName: "arrow.forward.circle.fill")
                .font(.title2)
                .foregroundStyle(theme.text.opacity(0.85))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Widget

struct WordWidget: Widget {
    let kind = "WordWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: WordWidgetIntent.self, provider: Provider()) { entry in
            WordWidgetView(entry: entry)
        }
        .configurationDisplayName("Англійське слово")
        .description("Слово, транскрипція і переклад. Змінюється автоматично.")
        .supportedFamilies([
            .systemSmall, .systemMedium,
            .accessoryRectangular, .accessoryInline, .accessoryCircular,
        ])
    }
}

@main
struct EnglishWordsWidgetBundle: WidgetBundle {
    var body: some Widget {
        WordWidget()
    }
}
