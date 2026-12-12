import SwiftUI

/// The current "word of the hour" (same rotation as the widget), with prev / next.
struct TodayView: View {
    @EnvironmentObject private var library: Library
    @State private var offset = 0

    private var word: Word {
        let slot = WordLibrary.slot(at: .now, intervalMinutes: 60)
        return WordLibrary.element(library.rotationPool, at: slot + offset)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    let current = word
                    WordCard(word: current)
                        .id(current.key)
                        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                                removal: .opacity))

                    HStack(spacing: 12) {
                        Button {
                            withAnimation { offset -= 1 }
                        } label: {
                            Image(systemName: "chevron.left").frame(width: 24, height: 24)
                        }
                        .buttonStyle(.bordered)

                        SpeakButton(text: current.en)

                        Button {
                            library.toggleLearned(current)
                        } label: {
                            Label(library.isLearned(current) ? "Вивчено" : "Знаю",
                                  systemImage: library.isLearned(current) ? "checkmark.circle.fill" : "checkmark.circle")
                        }
                        .buttonStyle(.bordered)

                        Button {
                            withAnimation { offset += 1 }
                        } label: {
                            Image(systemName: "chevron.right").frame(width: 24, height: 24)
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    progressBlock
                }
                .padding()
            }
            .navigationTitle("Слово години")
        }
    }

    private var progressBlock: some View {
        let total = library.words(for: .all).count
        let learnedCount = library.learned.count
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Вивчено").font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(learnedCount) з \(total)").font(.subheadline).foregroundStyle(.secondary)
            }
            ProgressView(value: Double(min(learnedCount, total)), total: Double(max(total, 1)))
            if !library.custom.isEmpty {
                Text("Моїх слів: \(library.custom.count)").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color(.secondarySystemBackground)))
    }
}
