import Foundation

/// User-saved items from «Спросить»: phrasals and ladder sentences.
enum AskSaveStore {
    private static let phrasalKey = "askSavedPhrasals_v1"
    private static let sentenceKey = "askSavedSentences_v1"

    static func phrasals() -> [PhrasalEntry] {
        load(phrasalKey)
    }

    static func sentences() -> [PhrasalEntry] {
        load(sentenceKey)
    }

    @discardableResult
    static func savePhrasal(en: String, ru: String, exampleEn: String, exampleRu: String) -> Bool {
        save(key: phrasalKey, en: en, ru: ru, exampleEn: exampleEn, exampleRu: exampleRu)
    }

    @discardableResult
    static func saveSentence(en: String, ru: String, exampleEn: String, exampleRu: String) -> Bool {
        save(key: sentenceKey, en: en, ru: ru, exampleEn: exampleEn, exampleRu: exampleRu)
    }

    private static func load(_ key: String) -> [PhrasalEntry] {
        guard let data = UserDefaults.standard.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([PhrasalEntry].self, from: data)) ?? []
    }

    private static func save(key: String, en: String, ru: String, exampleEn: String, exampleRu: String) -> Bool {
        let head = en.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !head.isEmpty else { return false }
        var items = load(key)
        let stamp = head.lowercased()
        items.removeAll { $0.en.lowercased() == stamp && $0.exampleEn == exampleEn }
        items.insert(
            PhrasalEntry(
                en: head,
                ru: ru.trimmingCharacters(in: .whitespacesAndNewlines),
                exampleEn: exampleEn.trimmingCharacters(in: .whitespacesAndNewlines),
                exampleRu: exampleRu.trimmingCharacters(in: .whitespacesAndNewlines)
            ),
            at: 0
        )
        guard let data = try? JSONEncoder().encode(items) else { return false }
        UserDefaults.standard.set(data, forKey: key)
        return true
    }
}
