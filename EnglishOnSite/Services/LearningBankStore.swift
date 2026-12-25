import Foundation

struct LearningBankEntry: Identifiable, Hashable {
    var id: String { LibraryItem.normalizeEN(en) + "|" + type.rawValue }
    let en: String
    let ru: String
    let example: String
    let exampleRu: String
    let meta: String
    let type: LibraryItemType

    init(en: String, ru: String, example: String, meta: String, type: LibraryItemType, exampleRu: String = "") {
        self.en = en
        self.ru = ru
        self.example = example
        self.exampleRu = exampleRu
        self.meta = meta
        self.type = type
    }
}

/// Bundled words / site phrasals / sentences (from CSV → JSON). Progress lives in LibraryItem.
enum LearningBankStore {
    private struct Pack: Codable {
        let version: Int?
        let items: [Row]
    }

    private struct Row: Codable {
        let en: String
        let ru: String?
        let example: String?
        let example_ru: String?
        let part_of_speech: String?
        let category: String?
    }

    static func words() -> [LearningBankEntry] {
        load(resource: "learning_words_v1", type: .word) { row in
            LearningBankEntry(
                en: row.en,
                ru: row.ru ?? "",
                example: row.example ?? "",
                meta: row.part_of_speech ?? "",
                type: .word
            )
        }
    }

    static func sitePhrasals() -> [LearningBankEntry] {
        let saved = AskSaveStore.phrasals().map { p in
            LearningBankEntry(en: p.en, ru: p.ru, example: p.exampleEn, meta: "спросил", type: .phrasal, exampleRu: p.exampleRu)
        }
        return saved + load(resource: "learning_phrasals_site_v1", type: .phrasal) { row in
            LearningBankEntry(
                en: row.en,
                ru: row.ru ?? "",
                example: row.example ?? "",
                meta: row.category ?? "site",
                type: .phrasal,
                exampleRu: row.example_ru ?? ""
            )
        }
    }

    static func sentences() -> [LearningBankEntry] {
        let saved = AskSaveStore.sentences().map { p in
            LearningBankEntry(
                en: p.exampleEn.isEmpty ? p.en : p.exampleEn,
                ru: p.exampleRu.isEmpty ? p.ru : p.exampleRu,
                example: "",
                meta: "спросил",
                type: .sentence
            )
        }
        return saved + load(resource: "learning_sentences_v1", type: .sentence) { row in
            LearningBankEntry(
                en: row.en,
                ru: row.ru ?? "",
                example: "",
                meta: row.category ?? "",
                type: .sentence
            )
        }
    }

    /// España travel bank (ES text lives in `en` field, RU gloss) — parity with EN learning bank.
    static func spainPhrases() -> [LearningBankEntry] {
        PhraseBank.spainAll().map { p in
            LearningBankEntry(
                en: p.en,
                ru: p.ru,
                example: p.tipRu,
                meta: p.tag,
                type: .sentence
            )
        }
    }

    private static func load(
        resource: String,
        type: LibraryItemType,
        map: (Row) -> LearningBankEntry
    ) -> [LearningBankEntry] {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pack = try? JSONDecoder().decode(Pack.self, from: data) else {
            return []
        }
        return pack.items
            .map(map)
            .filter { !$0.en.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
