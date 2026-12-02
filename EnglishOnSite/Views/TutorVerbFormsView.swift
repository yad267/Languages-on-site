import SwiftUI

/// B4 Формы глагола — EN GrammarPatterns / ES SpanishVerbPatterns.
struct TutorVerbFormsView: View {
    var contentMode: TutorContentMode = .site

    @State private var lemma = "need"
    @State private var tense: GrammarTense = .present
    @State private var esTense: SpanishVerbTense = .present
    @State private var person: SpanishPerson = .yo
    @State private var mode: Mode = .gap
    @State private var topic = "Safe Pass"
    @State private var item: GrammarAssignment?
    @State private var answer = ""
    @State private var feedback: String?
    @State private var revealed = false
    @State private var whySeed: String?

    private var isSpain: Bool { contentMode == .spain }

    private enum Mode: String, CaseIterable, Identifiable {
        case gap, toQuestion, toNegative, tenseShift
        var id: String { rawValue }
        func title(isSpain: Bool) -> String {
            switch self {
            case .gap: return isSpain ? "Спряжение" : "Fill gap"
            case .toQuestion: return isSpain ? "→ Лицо" : "→ Question"
            case .toNegative: return "→ Negative"
            case .tenseShift: return isSpain ? "Смена времени" : "Смена tense"
            }
        }
    }

    private var lemmas: [String] {
        switch contentMode {
        case .site:
            return ["need", "put", "sign", "check", "wear", "turn", "have", "be", "cut", "drill"]
        case .general:
            return ["take", "get", "make", "go", "come", "give", "want", "have", "be", "do"]
        case .spain:
            return TutorBankStore.spainCoreLemmas
        }
    }

    private var topics: [String] {
        switch contentMode {
        case .site:
            return ["Safe Pass", "PPE", "Tools", "CCTV"]
        case .general:
            return ["Home", "Food", "Travel", "Phone"]
        case .spain:
            return ["Aeropuerto", "Hostel", "Café", "Transporte"]
        }
    }

    private var spainModes: [Mode] { [.gap, .toQuestion, .toNegative, .tenseShift] }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Глагол", selection: $lemma) {
                    ForEach(lemmas, id: \.self) { Text($0) }
                }
                .pickerStyle(.menu)

                if isSpain {
                    Picker("Время", selection: $esTense) {
                        ForEach(SpanishVerbTense.allCases) { Text($0.titleRU).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: esTense) { _, _ in generate() }

                    Picker("Лицо", selection: $person) {
                        ForEach(SpanishVerbPatterns.drillPersons) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: person) { _, _ in generate() }
                } else {
                    Picker("Tense", selection: $tense) {
                        ForEach(GrammarTense.allCases) { Text($0.titleRU).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: tense) { _, _ in generate() }
                }

                Picker("Режим", selection: $mode) {
                    ForEach(spainModes) { Text($0.title(isSpain: isSpain)).tag($0) }
                }
                .pickerStyle(.menu)
                .onChange(of: mode) { _, _ in generate() }

                Picker("Тема", selection: $topic) {
                    ForEach(topics, id: \.self) { Text($0) }
                }
                .onChange(of: topic) { _, _ in generate() }
                .onChange(of: lemma) { _, _ in generate() }

                Button("Сгенерировать") { generate() }
                    .buttonStyle(.borderedProminent)

                if let item {
                    Text(item.promptEN)
                        .font(.title3.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(item.promptRU)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    TextField(isSpain ? "Ответ ES" : "Ответ", text: $answer)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    if let feedback {
                        Text(feedback).font(.headline)
                            .foregroundStyle((item.matches(answer) && revealed) ? .green : .orange)
                    }
                    if revealed {
                        Text("Ожидаем: \(item.expected.first ?? "—")")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Button("Проверить") { check() }
                            .buttonStyle(.borderedProminent)
                        if revealed {
                            Button("Ещё раз") { generate() }
                            Button("Почему?") { whySeed = "почему: \(item.expected.first ?? "")" }
                        }
                    }
                }
            }
            .padding(16)
            .onTapGesture { NavChrome.dismissKeyboard() }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(isSpain ? "Спряжение" : "Формы глагола")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $whySeed) { TutorWhyView(initialQuestion: $0) }
        .onAppear {
            TutorBankStore.setMode(contentMode)
            if !lemmas.contains(lemma) { lemma = lemmas[0] }
            if !topics.contains(topic) { topic = topics[0] }
            generate()
        }
    }

    private func generate() {
        TutorBankStore.setMode(contentMode)
        if isSpain {
            generateSpain()
            return
        }
        guard let verb = TutorBankStore.verb(named: lemma) else {
            feedback = "Нет глагола \(lemma) в банке"
            item = nil
            return
        }
        switch mode {
        case .gap:
            item = GrammarPatterns.fillGap(verb: verb, tense: tense, siteTopic: topic, subject: .they)
        case .toQuestion:
            item = GrammarPatterns.transform(
                verb: verb, from: .statement, to: .question, tense: tense, siteTopic: topic, subject: .they
            )
        case .toNegative:
            item = GrammarPatterns.transform(
                verb: verb, from: .statement, to: .negative, tense: tense, siteTopic: topic, subject: .they
            )
        case .tenseShift:
            let target = tense
            let source: GrammarTense = {
                switch target {
                case .present: return .past
                case .past: return .present
                case .future: return .present
                }
            }()
            let src = GrammarPatterns.buildLine(
                verb: verb, tense: source, speechAct: .statement, subject: .they, noun: "gate"
            )
            let dst = GrammarPatterns.buildLine(
                verb: verb, tense: target, speechAct: .statement, subject: .they, noun: "gate"
            )
            item = GrammarAssignment(
                kind: "tense",
                promptEN: "→ \(target.titleRU): \(src)",
                promptRU: "Смени время на \(target.titleRU).",
                expected: [dst],
                siteTopic: topic,
                verbLemma: verb.lemma,
                tense: target,
                speechAct: .statement
            )
        }
        answer = ""
        feedback = nil
        revealed = false
    }

    private func generateSpain() {
        guard let verb = TutorBankStore.spanishVerb(named: lemma) else {
            feedback = "Нет глагола \(lemma) в банке ES"
            item = nil
            return
        }
        switch mode {
        case .gap:
            item = SpanishVerbPatterns.fillGap(
                verb: verb, person: person, tense: esTense, siteTopic: topic
            )
        case .toQuestion:
            let other = SpanishVerbPatterns.drillPersons.filter { $0 != person }.randomElement() ?? .tu
            item = SpanishVerbPatterns.personShift(
                verb: verb, from: person, to: other, tense: esTense, siteTopic: topic
            )
        case .toNegative:
            item = SpanishVerbPatterns.toNegative(
                verb: verb, person: person, tense: esTense, siteTopic: topic
            )
        case .tenseShift:
            item = SpanishVerbPatterns.tenseShift(
                verb: verb, person: person, target: esTense, siteTopic: topic
            )
        }
        answer = ""
        feedback = nil
        revealed = false
    }

    private func check() {
        NavChrome.dismissKeyboard()
        guard let item else { return }
        revealed = true
        feedback = item.matches(answer) ? "Ок" : "Сверь с ответом"
    }
}
