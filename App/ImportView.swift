import SwiftUI
import UniformTypeIdentifiers

struct ImportView: View {
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss

    @State private var text = ""
    @State private var listName = ImportView.defaultListName()
    @State private var autoFill = true
    @State private var showFilePicker = false
    @State private var errorMessage: String?

    private var parsed: [Word] {
        let name = listName.trimmingCharacters(in: .whitespaces)
        return ImportParser.parse(text, list: name.isEmpty ? nil : name)
    }

    var body: some View {
        let words = parsed
        NavigationStack {
            Form {
                Section {
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("apple - яблуко\nborrow | ˈbɒrəʊ | позичати\nthrough\n…")
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 5)
                        }
                        TextEditor(text: $text)
                            .frame(minHeight: 170)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    HStack {
                        PasteButton(payloadType: String.self) { strings in
                            Task { @MainActor in append(strings.joined(separator: "\n")) }
                        }
                        .labelStyle(.titleAndIcon)
                        Spacer()
                        Button {
                            showFilePicker = true
                        } label: {
                            Label("Файл", systemImage: "doc")
                        }
                        .buttonStyle(.bordered)
                    }
                } header: {
                    Text("Список слів — по одному в рядку")
                } footer: {
                    Text("Можна лише слово, або «слово - переклад», або «слово | транскрипція | переклад | приклад». Таблицю з Excel / Google Sheets просто скопіюй і встав. Файли: .txt, .csv.")
                }

                Section {
                    TextField("Назва списку (напр. «Урок 5»)", text: $listName)
                    Toggle("Знайти транскрипцію й переклад онлайн", isOn: $autoFill)
                } footer: {
                    Text("Для слів без транскрипції чи перекладу додаток спитає безкоштовні сервіси dictionaryapi.dev і MyMemory. Переклад машинний — перевір його.")
                }

                if !words.isEmpty {
                    Section("Буде додано: \(words.count)") {
                        ForEach(words.prefix(100)) { word in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(word.en).font(.headline)
                                    if !word.transcription.isEmpty {
                                        Text(word.transcription).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Text(word.uk.isEmpty ? (autoFill ? "знайду…" : "—") : word.uk)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        if words.count > 100 {
                            Text("…і ще \(words.count - 100)").foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Імпорт слів")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Додати") { importWords(words) }
                        .disabled(words.isEmpty)
                }
            }
            .fileImporter(isPresented: $showFilePicker,
                          allowedContentTypes: [.plainText, .commaSeparatedText, .tabSeparatedText, .text]) { result in
                readFile(result)
            }
            .alert("Не вдалося прочитати файл", isPresented: Binding(get: { errorMessage != nil },
                                                                   set: { if !$0 { errorMessage = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private func append(_ newText: String) {
        text += (text.isEmpty || text.hasSuffix("\n") ? "" : "\n") + newText
    }

    private func readFile(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            if let content = try? String(contentsOf: url, encoding: .utf8) {
                append(content)
            } else {
                errorMessage = "Збережи файл як текст у кодуванні UTF-8 (.txt або .csv)."
            }
        case .failure(let error):
            errorMessage = error.localizedDescription
        }
    }

    private func importWords(_ words: [Word]) {
        library.add(words)
        if autoFill {
            library.lookUpMissing(keys: words.map(\.key))
        }
        dismiss()
    }

    private static func defaultListName() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM"
        return "Урок \(formatter.string(from: .now))"
    }
}
