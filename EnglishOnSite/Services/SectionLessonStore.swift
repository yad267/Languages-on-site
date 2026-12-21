import Foundation

struct LessonSectionInfo: Identifiable, Hashable, Codable {
    let id: String
    let titleRu: String
    let titleEn: String
    let track: String
    let lessonIds: [String]
    let lessonCount: Int

    enum CodingKeys: String, CodingKey {
        case id, track
        case titleRu = "title_ru"
        case titleEn = "title_en"
        case lessonIds = "lesson_ids"
        case lessonCount = "lesson_count"
    }
}

/// Bundled Onsite / Regular / Spain subsection lessons.
enum SectionLessonStore {
    private struct Pack: Codable {
        let version: Int?
        let track: String?
        let sections: [LessonSectionInfo]
        let lessons: [Lesson]
    }

    private static var onsitePack: Pack?
    private static var regularPack: Pack?
    private static var spainPack: Pack?

    private static func load(resource: String) -> Pack? {
        guard let url = Bundle.main.url(forResource: resource, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pack = try? JSONDecoder().decode(Pack.self, from: data) else {
            return nil
        }
        return pack
    }

    private static func onsite() -> Pack {
        if let onsitePack { return onsitePack }
        let p = load(resource: "lessons_onsite_sections_v1") ?? Pack(version: 1, track: "onsite", sections: [], lessons: [])
        onsitePack = p
        return p
    }

    private static func regular() -> Pack {
        if let regularPack { return regularPack }
        let p = load(resource: "lessons_regular_sections_v1") ?? Pack(version: 1, track: "regular", sections: [], lessons: [])
        regularPack = p
        return p
    }

    private static func spain() -> Pack {
        if let spainPack { return spainPack }
        let p = load(resource: "lessons_spain_sections_v1") ?? Pack(version: 1, track: "spain", sections: [], lessons: [])
        spainPack = p
        return p
    }

    private static func pack(for track: AppLearningMode) -> Pack {
        switch track {
        case .onSite: return onsite()
        case .regular: return regular()
        case .spain: return spain()
        }
    }

    static func sections(track: AppLearningMode) -> [LessonSectionInfo] {
        pack(for: track).sections
    }

    static func lessons(sectionId: String, track: AppLearningMode, level: CEFRLevel? = nil) -> [Lesson] {
        let pack = pack(for: track)
        let ids = Set(pack.sections.first(where: { $0.id == sectionId })?.lessonIds ?? [])
        return pack.lessons
            .filter { ids.contains($0.id) }
            .filter { lesson in
                guard let level else { return true }
                return lesson.tags.contains(level.rawValue)
            }
            .sorted { ($0.order ?? 0) < ($1.order ?? 0) }
    }

    static func levels(track: AppLearningMode) -> [CEFRLevel] {
        let tags = Set(pack(for: track).lessons.flatMap(\.tags))
        return CEFRLevel.allCases.filter { tags.contains($0.rawValue) }
    }

    static func lessonCount(sectionId: String, track: AppLearningMode, level: CEFRLevel) -> Int {
        lessons(sectionId: sectionId, track: track, level: level).count
    }

    static func lesson(id: String) -> Lesson? {
        onsite().lessons.first(where: { $0.id == id })
            ?? regular().lessons.first(where: { $0.id == id })
            ?? spain().lessons.first(where: { $0.id == id })
    }

    static func warmUp() {
        _ = onsite()
        _ = regular()
        _ = spain()
    }
}
