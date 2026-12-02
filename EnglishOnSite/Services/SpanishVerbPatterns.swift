import Foundation

/// Present / pretérito person for Spanish conjugation drills (Duolingo-style).
enum SpanishPerson: String, CaseIterable, Identifiable {
    case yo, tu, el, nosotros, vosotros, ellos

    var id: String { rawValue }

    var title: String {
        switch self {
        case .yo: return "yo"
        case .tu: return "tú"
        case .el: return "él/ella"
        case .nosotros: return "nosotros"
        case .vosotros: return "vosotros"
        case .ellos: return "ellos"
        }
    }

    var pronoun: String {
        switch self {
        case .yo: return "yo"
        case .tu: return "tú"
        case .el: return "él"
        case .nosotros: return "nosotros"
        case .vosotros: return "vosotros"
        case .ellos: return "ellos"
        }
    }
}

enum SpanishVerbTense: String, CaseIterable, Identifiable {
    case present, preterite
    var id: String { rawValue }
    var titleRU: String {
        switch self {
        case .present: return "Presente"
        case .preterite: return "Pretérito"
        }
    }
}

struct SpanishVerbEntry: Codable, Identifiable, Hashable {
    var id: String { lemma }
    let lemma: String
    let yo: String
    let tu: String
    let el: String
    let nosotros: String
    let vosotros: String
    let ellos: String
    let pretYo: String
    let pretTu: String
    let pretEl: String
    let pp: String
    let type: String
    let ru: String

    enum CodingKeys: String, CodingKey {
        case lemma, yo, tu, el, nosotros, vosotros, ellos, pp, type, ru
        case pretYo = "pret_yo"
        case pretTu = "pret_tu"
        case pretEl = "pret_el"
    }

    func form(person: SpanishPerson, tense: SpanishVerbTense) -> String {
        switch tense {
        case .present:
            switch person {
            case .yo: return yo
            case .tu: return tu
            case .el: return el
            case .nosotros: return nosotros
            case .vosotros: return vosotros
            case .ellos: return ellos
            }
        case .preterite:
            // Bank stores yo/tú/él; map plural via common regular endings when missing.
            switch person {
            case .yo: return pretYo
            case .tu: return pretTu
            case .el: return pretEl
            case .nosotros:
                if type == "ar" { return stemForPret() + "amos" }
                return stemForPret() + "imos"
            case .vosotros:
                if type == "ar" { return stemForPret() + "asteis" }
                return stemForPret() + "isteis"
            case .ellos:
                if type == "ar" { return stemForPret() + "aron" }
                if ["ir", "er"].contains(type) || type == "irregular" {
                    // Common irregulars with full stem change in 3pl:
                    switch lemma {
                    case "ir", "ser": return "fueron"
                    case "tener": return "tuvieron"
                    case "querer": return "quisieron"
                    case "poder": return "pudieron"
                    case "estar": return "estuvieron"
                    case "hacer": return "hicieron"
                    case "dar": return "dieron"
                    case "pedir": return "pidieron"
                    default: return stemForPret() + "ieron"
                    }
                }
                return stemForPret() + "ieron"
            }
        }
    }

    private func stemForPret() -> String {
        // Derive from pret_yo by stripping last vowel ending (é/í/e).
        let y = pretYo
        if y.hasSuffix("é") || y.hasSuffix("í") { return String(y.dropLast()) }
        if y.hasSuffix("e") { return String(y.dropLast()) }
        if y.hasSuffix("i") { return String(y.dropLast()) }
        return y
    }
}

/// Invisible engine for ES conjugation micro-tasks (mirrors GrammarPatterns for EN).
/// Spanish has no phrasal verbs — this is the España stand-in for EN phrasal drills.
@MainActor
enum SpanishVerbPatterns {
    /// Core persons for reliable bank forms (yo / tú / él).
    static let drillPersons: [SpanishPerson] = [.yo, .tu, .el]

    static let travelNouns = [
        "el hotel", "el billete", "la maleta", "el café", "el tren",
        "la cuenta", "la habitación", "el aeropuerto", "el mapa", "la mesa",
    ]

    static func fillGap(
        verb: SpanishVerbEntry,
        person: SpanishPerson,
        tense: SpanishVerbTense,
        siteTopic: String
    ) -> GrammarAssignment {
        let form = verb.form(person: person, tense: tense)
        let noun = travelNouns.randomElement() ?? "el hotel"
        let promptES = "\(person.pronoun) ____ (\(verb.lemma)) · \(siteTopic)"
        let promptRU = "Поставь форму \(tense.titleRU) для \(person.title). (\(verb.ru))"
        return GrammarAssignment(
            kind: "es_gap",
            promptEN: promptES,
            promptRU: promptRU,
            expected: [form, "\(person.pronoun) \(form)", "\(person.pronoun) \(form) \(noun)"],
            siteTopic: siteTopic,
            verbLemma: verb.lemma,
            tense: tense == .present ? .present : .past,
            speechAct: .statement
        )
    }

    static func toNegative(
        verb: SpanishVerbEntry,
        person: SpanishPerson,
        tense: SpanishVerbTense,
        siteTopic: String
    ) -> GrammarAssignment {
        let form = verb.form(person: person, tense: tense)
        let src = "\(person.pronoun) \(form)"
        let dst = "\(person.pronoun) no \(form)"
        return GrammarAssignment(
            kind: "es_neg",
            promptEN: "→ Negativo: \(src)",
            promptRU: "Сделай отрицание (добавь no).",
            expected: [dst, "no \(form)"],
            siteTopic: siteTopic,
            verbLemma: verb.lemma,
            tense: tense == .present ? .present : .past,
            speechAct: .negative
        )
    }

    static func personShift(
        verb: SpanishVerbEntry,
        from: SpanishPerson,
        to: SpanishPerson,
        tense: SpanishVerbTense,
        siteTopic: String
    ) -> GrammarAssignment {
        let srcForm = verb.form(person: from, tense: tense)
        let dstForm = verb.form(person: to, tense: tense)
        let src = "\(from.pronoun) \(srcForm)"
        let dst = "\(to.pronoun) \(dstForm)"
        return GrammarAssignment(
            kind: "es_person",
            promptEN: "→ \(to.title): \(src)",
            promptRU: "Смени лицо на \(to.title).",
            expected: [dst, dstForm],
            siteTopic: siteTopic,
            verbLemma: verb.lemma,
            tense: tense == .present ? .present : .past,
            speechAct: .statement
        )
    }

    static func tenseShift(
        verb: SpanishVerbEntry,
        person: SpanishPerson,
        target: SpanishVerbTense,
        siteTopic: String
    ) -> GrammarAssignment {
        let source: SpanishVerbTense = target == .present ? .preterite : .present
        let srcForm = verb.form(person: person, tense: source)
        let dstForm = verb.form(person: person, tense: target)
        let src = "\(person.pronoun) \(srcForm)"
        let dst = "\(person.pronoun) \(dstForm)"
        return GrammarAssignment(
            kind: "es_tense",
            promptEN: "→ \(target.titleRU): \(src)",
            promptRU: "Смени время на \(target.titleRU).",
            expected: [dst, dstForm],
            siteTopic: siteTopic,
            verbLemma: verb.lemma,
            tense: target == .present ? .present : .past,
            speechAct: .statement
        )
    }

    /// Worksheet like GrammarPatterns.worksheet — gap / neg / person / tense mix.
    static func worksheet(
        verbs: [SpanishVerbEntry],
        siteTopic: String,
        count: Int = 8
    ) -> [GrammarAssignment] {
        guard !verbs.isEmpty else { return [] }
        var out: [GrammarAssignment] = []
        out.reserveCapacity(count)
        for i in 0..<count {
            let verb = verbs[i % verbs.count]
            let person = drillPersons.randomElement() ?? .yo
            let tense: SpanishVerbTense = (i % 3 == 2) ? .preterite : .present
            switch i % 4 {
            case 0:
                out.append(fillGap(verb: verb, person: person, tense: tense, siteTopic: siteTopic))
            case 1:
                out.append(toNegative(verb: verb, person: person, tense: tense, siteTopic: siteTopic))
            case 2:
                let other = drillPersons.filter { $0 != person }.randomElement() ?? .tu
                out.append(personShift(verb: verb, from: person, to: other, tense: tense, siteTopic: siteTopic))
            default:
                out.append(tenseShift(verb: verb, person: person, target: tense, siteTopic: siteTopic))
            }
        }
        return out
    }

    /// Gap sentence with blanked conjugated form (travel context).
    static func sentenceGap(
        verb: SpanishVerbEntry,
        person: SpanishPerson = .yo,
        tense: SpanishVerbTense = .present,
        siteTopic: String = "Viaje"
    ) -> GrammarAssignment {
        let form = verb.form(person: person, tense: tense)
        let noun = travelNouns.randomElement() ?? "el hotel"
        let promptES: String
        switch person {
        case .yo:
            promptES = "Yo ____ \(noun). (\(verb.lemma))"
        case .tu:
            promptES = "¿Tú ____ \(noun)? (\(verb.lemma))"
        case .el:
            promptES = "Él ____ \(noun). (\(verb.lemma))"
        default:
            promptES = "\(person.pronoun) ____ \(noun). (\(verb.lemma))"
        }
        return GrammarAssignment(
            kind: "es_sentence",
            promptEN: promptES,
            promptRU: "\(siteTopic): форма \(tense.titleRU) · \(verb.ru)",
            expected: [form, "\(person.pronoun) \(form)", form + " " + noun],
            siteTopic: siteTopic,
            verbLemma: verb.lemma,
            tense: tense == .present ? .present : .past,
            speechAct: .statement
        )
    }

    /// Speak / pairs deck: conjugated line + RU gloss (replaces EN phrasal deck).
    static func speakLine(
        verb: SpanishVerbEntry,
        person: SpanishPerson,
        tense: SpanishVerbTense
    ) -> (es: String, ru: String) {
        let form = verb.form(person: person, tense: tense)
        let es = "\(person.pronoun) \(form)"
        let ru = "\(person.title) · \(verb.ru) (\(tense.titleRU))"
        return (es, ru)
    }
}
