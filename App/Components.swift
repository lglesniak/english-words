import AVFoundation
import SwiftUI

/// Big themed card: word, transcription, translation, example.
struct WordCard: View {
    @EnvironmentObject private var library: Library
    let word: Word
    var showTranslation = true

    var body: some View {
        let theme = library.theme
        VStack(spacing: 10) {
            if let list = word.list {
                Text(list)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(theme.text.opacity(0.15)))
            }
            Text(word.en)
                .font(.system(size: 42, weight: .bold, design: .rounded))
                .foregroundStyle(theme.highlight)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
            if !word.transcription.isEmpty {
                Text(word.transcription)
                    .font(.title3)
                    .opacity(0.8)
            }
            if showTranslation {
                Text(word.uk.isEmpty ? "—" : word.uk)
                    .font(.title2.weight(.medium))
                    .multilineTextAlignment(.center)
                if let example = word.ex, !example.isEmpty {
                    Text(example)
                        .font(.callout)
                        .italic()
                        .opacity(0.85)
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
            }
        }
        .foregroundStyle(theme.text)
        .padding(28)
        .frame(maxWidth: .infinity, minHeight: 260)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(theme.background))
        .shadow(color: (theme.gradient.last ?? .black).opacity(0.3), radius: 16, y: 8)
    }
}

struct WordRow: View {
    @EnvironmentObject private var library: Library
    let word: Word

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(word.en).font(.headline)
                if !word.transcription.isEmpty {
                    Text(word.transcription).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(word.uk.isEmpty ? "—" : word.uk)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
            if library.isLearned(word) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            }
        }
    }
}

struct SpeakButton: View {
    let text: String

    var body: some View {
        Button {
            Speaker.shared.speak(text)
        } label: {
            Label("Вимова", systemImage: "speaker.wave.2.fill")
        }
        .buttonStyle(.bordered)
    }
}

final class Speaker {
    static let shared = Speaker()
    private let synthesizer = AVSpeechSynthesizer()

    func speak(_ text: String) {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = 0.45
        synthesizer.speak(utterance)
    }
}
