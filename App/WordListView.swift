import SwiftUI

struct WordListView: View {
    @EnvironmentObject private var library: Library
    @State private var query = ""
    @State private var source: WordSource = .all
    @State private var listFilter: String?
    @State private var showImport = false
    @State private var showAdd = false
    @State private var listToDelete: String?

    private var filtered: [Word] {
        var words = library.words(for: source)
        if let listFilter {
            words = words.filter { $0.list == listFilter }
        }
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        if !q.isEmpty {
            words = words.filter { $0.en.lowercased().contains(q) || $0.uk.lowercased().contains(q) }
        }
        return words
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Набір", selection: $source) {
                        ForEach(WordSource.allCases) { Text($0.shortTitle).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                if source != .builtIn, !library.lists.isEmpty {
                    Section {
                        listChips
                            .listRowBackground(Color.clear)
                            .listRowInsets(EdgeInsets())
                    }
                }

                let words = filtered
                Section(header: Text("\(words.count) слів")) {
                    ForEach(words) { word in
                        NavigationLink(value: word) {
                            WordRow(word: word)
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                library.toggleLearned(word)
                            } label: {
                                Label(library.isLearned(word) ? "Ще вчу" : "Знаю", systemImage: "checkmark")
                            }
                            .tint(.green)
                        }
                        .swipeActions(edge: .trailing) {
                            if library.isCustom(word) {
                                Button(role: .destructive) {
                                    library.delete(keys: [word.key])
                                } label: {
                                    Label("Видалити", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .overlay {
                if source == .custom && library.custom.isEmpty {
                    ContentUnavailableView {
                        Label("Тут будуть твої слова", systemImage: "text.badge.plus")
                    } description: {
                        Text("Встав список слів від вчителя — транскрипцію й переклад додаток знайде сам.")
                    } actions: {
                        Button("Імпортувати список") { showImport = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else if filtered.isEmpty && !query.isEmpty {
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Словник")
            .navigationDestination(for: Word.self) { WordDetailView(word: $0) }
            .searchable(text: $query, prompt: "Пошук англійською або українською")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { showAdd = true } label: { Label("Додати слово", systemImage: "plus") }
                        Button { showImport = true } label: { Label("Імпорт списку", systemImage: "square.and.arrow.down") }
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showImport) { ImportView() }
            .sheet(isPresented: $showAdd) { WordEditView(word: nil) }
            .onChange(of: source) { listFilter = nil }
            .confirmationDialog("Видалити список «\(listToDelete ?? "")» з усіма словами?",
                                isPresented: Binding(get: { listToDelete != nil }, set: { if !$0 { listToDelete = nil } }),
                                titleVisibility: .visible) {
                Button("Видалити", role: .destructive) {
                    if let name = listToDelete {
                        library.deleteList(name)
                        if listFilter == name { listFilter = nil }
                    }
                    listToDelete = nil
                }
            }
        }
    }

    private var listChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("Усі списки", selected: listFilter == nil) { listFilter = nil }
                ForEach(library.lists, id: \.self) { name in
                    chip(name, selected: listFilter == name) { listFilter = name }
                        .contextMenu {
                            Button(role: .destructive) { listToDelete = name } label: {
                                Label("Видалити список", systemImage: "trash")
                            }
                        }
                }
            }
            .padding(.vertical, 4)
        }
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(selected ? library.theme.accent : Color(.secondarySystemBackground)))
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }
}

struct WordDetailView: View {
    @EnvironmentObject private var library: Library
    let word: Word
    @State private var editing = false

    private var current: Word { library.word(forKey: word.key) ?? word }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                WordCard(word: current)
                HStack(spacing: 12) {
                    SpeakButton(text: current.en)
                    Button {
                        library.toggleLearned(current)
                    } label: {
                        Label(library.isLearned(current) ? "Вивчено" : "Позначити вивченим",
                              systemImage: library.isLearned(current) ? "checkmark.circle.fill" : "checkmark.circle")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
        }
        .navigationTitle(current.en)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Змінити") { editing = true }
        }
        .sheet(isPresented: $editing) { WordEditView(word: current) }
    }
}
