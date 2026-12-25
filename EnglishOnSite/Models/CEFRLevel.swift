import Foundation

/// Shared CEFR A1…C2 for Onsite + Regular banks.
enum CEFRLevel: String, CaseIterable, Identifiable, Hashable, Codable {
    case a1 = "A1"
    case a2 = "A2"
    case b1 = "B1"
    case b2 = "B2"
    case c1 = "C1"
    case c2 = "C2"

    var id: String { rawValue }

    var titleRU: String {
        switch self {
        case .a1: return "A1 · старт"
        case .a2: return "A2 · база"
        case .b1: return "B1 · увереннее"
        case .b2: return "B2 · сложнее"
        case .c1: return "C1 · продвинутый"
        case .c2: return "C2 · почти носитель"
        }
    }

    var blurbRU: String {
        switch self {
        case .a1: return "Уроки уровня A1"
        case .a2: return "Уроки уровня A2"
        case .b1: return "Уроки уровня B1"
        case .b2: return "Уроки уровня B2"
        case .c1: return "Уроки уровня C1"
        case .c2: return "Уроки уровня C2"
        }
    }
}
