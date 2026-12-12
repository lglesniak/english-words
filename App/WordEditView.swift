import SwiftUI

/// Add a new word or edit an existing one (editing a built-in word saves a personal copy).
struct WordEditView: View {
    @EnvironmentObject private var library: Library
    @Environment(\.dismiss) private var dismiss

    private let original: Word?
    @State private var en: String
    @State private var ipa: String
    @State private var uk: String
    @State private var ex: String
    @State private var list: String
    @State private var looking = false
    @State private var lookupFailed = false

    init(word: Word?) {
        original = word
        _en = State(initialValue: word?.en ?? "")
        _ipa = State(initialValue: word?.ipa ?? "")
        _uk = State(initialValue: word?.uk ?? "")
        _ex = State(initialValue: word?.ex ?? "")
        _list = State(initialValue: word?.list ?? "")
    }

    private var trimmedEn: String { en.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Слово") {
                    TextField("Англійське слово або фраза", text: $en)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Транскрипція", text: $ipa)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    TextField("Переклад", text: $uk)
                }

                Section("Додатково") {
                    TextField("Приклад речення", text: $ex, axis: .vertical)
                    TextField("Список (напр. «Урок 5»)", text: $list)
                }

                Section {
                    Button {
                        Task { await lookUp() }
                    } label: {
                        HStack {
                            Label("Знайти транскрипцію й переклад", systemImage: "wand.and.stars")
                            if looking {
                                Spacer()
                                ProgressView()
                            }
                        }
                    }
                    .disabled(trimmedEn.isEmpty || looking)
                } footer: {
                    if lookupFailed {
                        Text("Нічого не знайдено. Перевір написання або інтернет.")
                    }
                }

                if let original, library.isCustom(original) {
                    Section {
                        Button("Видалити слово", role: .destructive) {
                            library.delete(keys: [original.key])
                            dismiss()
                        }
                    }
                }
            }
            .navigationTitle(original == nil ? "Нове слово" : "Редагування")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Зберегти") { save() }
                        .disabled(trimmedEn.isEmpty)
                }
            }
        }
    }

    private func save() {
        let word = Word(
            en: trimmedEn,
            ipa: nonEmpty(OnlineLookup.cleanIPA(ipa)),
            uk: uk.trimmingCharacters(in: .whitespacesAndNewlines),
            ex: nonEmpty(ex),
            list: nonEmpty(list)
        )
        library.upsert(word, replacing: original?.key)
        dismiss()
    }

    private func lookUp() async {
        looking = true
        lookupFailed = false
        let found = await OnlineLookup.lookup(trimmedEn, needTranslation: uk.isEmpty)
        if ipa.isEmpty, let value = found.ipa { ipa = value }
        if uk.isEmpty, let value = found.translation { uk = value }
        if ex.isEmpty, let value = found.example { ex = value }
        lookupFailed = found.ipa == nil && found.translation == nil && found.example == nil
        looking = false
    }

    private func nonEmpty(_ value: String) -> String? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
