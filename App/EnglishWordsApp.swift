import SwiftUI

@main
struct EnglishWordsApp: App {
    @StateObject private var library = Library()
    @State private var openedWord: Word?

    var body: some Scene {
        WindowGroup {
            RootView(openedWord: $openedWord)
                .environmentObject(library)
                .tint(library.theme.accent)
                .onOpenURL { url in
                    // englishwords://word?en=<word>, opened from the widget
                    guard url.scheme == "englishwords", url.host == "word",
                          let en = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                              .queryItems?.first(where: { $0.name == "en" })?.value else { return }
                    openedWord = library.word(forKey: en)
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var library: Library
    @Binding var openedWord: Word?

    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Слово", systemImage: "sparkles") }
            WordListView()
                .tabItem { Label("Словник", systemImage: "books.vertical") }
            PracticeView()
                .tabItem { Label("Тренування", systemImage: "rectangle.on.rectangle.angled") }
            SettingsView()
                .tabItem { Label("Налаштування", systemImage: "paintpalette") }
        }
        .overlay(alignment: .top) {
            if let progress = library.lookupProgress {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Шукаю транскрипції й переклади: \(progress.done) з \(progress.total)")
                        .font(.footnote.weight(.medium))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.thinMaterial, in: Capsule())
                .padding(.top, 4)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: library.lookupProgress)
        .sheet(item: $openedWord) { word in
            NavigationStack {
                WordDetailView(word: word)
            }
            .presentationDetents([.medium, .large])
        }
    }
}
