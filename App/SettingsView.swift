import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var library: Library
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Оформлення") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
                        ForEach(AppTheme.allCases) { theme in
                            themeTile(theme)
                        }
                    }
                    .padding(.vertical, 6)
                }

                Section {
                    Picker("Слова у віджеті", selection: $library.widgetSource) {
                        ForEach(WordSource.allCases) { Text($0.title).tag($0) }
                    }
                    Toggle("Не показувати вивчені", isOn: $library.skipLearned)
                } header: {
                    Text("Віджет")
                } footer: {
                    Text("Як часто змінювати слово і чи показувати переклад — налаштовується в самому віджеті: затисни його → «Редагувати віджет».")
                }

                Section("Як додати віджет") {
                    instruction("1.circle.fill", "Головний екран: затисни порожнє місце → «Редагувати» → «Додати віджет» → English Words.")
                    instruction("2.circle.fill", "Екран блокування: затисни екран блокування → «Налаштувати» → «Екран блокування» → поле віджетів → English Words.")
                    instruction("3.circle.fill", "Стрілка на віджеті головного екрана показує наступне слово.")
                }

                Section("Прогрес") {
                    LabeledContent("Вивчено слів", value: "\(library.learned.count)")
                    LabeledContent("Моїх слів", value: "\(library.custom.count)")
                    LabeledContent("Базовий набір", value: "\(WordLibrary.builtIn.count)")
                    Button("Скинути прогрес", role: .destructive) { confirmReset = true }
                }
            }
            .navigationTitle("Налаштування")
            .confirmationDialog("Скинути всі позначки «вивчено»?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Скинути", role: .destructive) { library.resetProgress() }
            }
        }
    }

    private func themeTile(_ theme: AppTheme) -> some View {
        let selected = library.theme == theme
        return Button {
            withAnimation { library.theme = theme }
        } label: {
            VStack(spacing: 6) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(theme.background)
                    .frame(height: 70)
                    .overlay {
                        VStack(spacing: 2) {
                            Text("word").font(.system(.headline, design: .rounded)).foregroundStyle(theme.highlight)
                            Text("слово").font(.caption).foregroundStyle(theme.text)
                        }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(selected ? theme.accent : .clear, lineWidth: 3)
                    }
                Text(theme.name)
                    .font(.caption.weight(selected ? .semibold : .regular))
                    .foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
    }

    private func instruction(_ icon: String, _ text: String) -> some View {
        Label {
            Text(text).font(.subheadline)
        } icon: {
            Image(systemName: icon).foregroundStyle(library.theme.accent)
        }
    }
}
