import SwiftUI

/// España stand-in for «Phrasal · лесенка»: gap → перевод → своя форма (conjugation ladder).
struct TutorSpanishLadderView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var lemmaFilter = "mixed"
    @State private var deck: [SpanishVerbEntry] = []
    @State private var index = 0
    @State private var stage: Stage = .gap
    @State private var answer = ""
    @State private var feedback: String?
    @State private var revealed = false
    @State private var item: GrammarAssignment?
    @State private var streak = 0

    private enum Stage: Int, CaseIterable, Identifiable {
        case gap = 1, translate = 2, produce = 3
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .gap: return "1 · Спряжение"
            case .translate: return "2 · Перевод формы"
            case .produce: return "3 · Своя форма"
            }
        }
    }

    private var filters: [String] {
        ["mixed"] + TutorBankStore.spainCoreLemmas
    }

    private var current: SpanishVerbEntry? {
        guard deck.indices.contains(index) else { return nil }
        return deck[index]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Глагол", selection: $lemmaFilter) {
                    ForEach(filters, id: \.self) { Text($0 == "mixed" ? "Смешанный" : $0) }
                }
                .pickerStyle(.menu)
                .onChange(of: lemmaFilter) { _, _ in rebuild() }

                Picker("Этап", selection: $stage) {
                    ForEach(Stage.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .onChange(of: stage) { _, _ in makeItem() }

                Text("\(min(index + 1, max(deck.count, 1))) / \(max(deck.count, 1)) · streak \(streak)")
                    .font(.headline)

                if let item {
                    Text(item.promptEN)
                        .font(.title3.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(item.promptRU)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    TextField("Ответ", text: $answer)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()

                    if let feedback {
                        Text(feedback).font(.headline)
                            .foregroundStyle(revealed && !item.matches(answer) ? .orange : .green)
                    }
                    if revealed {
                        Text("Ответ: \(item.expected.first ?? "—")")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Button("Проверить") { check() }
                            .buttonStyle(.borderedProminent)
                        if revealed {
                            Button("Дальше") { advance() }
                        }
                    }
                } else {
                    Text("Нет глаголов ES в банке")
                        .foregroundStyle(.secondary)
                    Button("Обновить") { rebuild() }
                }
            }
            .padding(16)
            .onTapGesture { NavChrome.dismissKeyboard() }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Глагол · лесенка")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            TutorBankStore.setMode(.spain)
            rebuild()
        }
    }

    private func rebuild() {
        TutorBankStore.setMode(.spain)
        if lemmaFilter == "mixed" {
            deck = TutorBankStore.spainCoreLemmas.compactMap { TutorBankStore.spanishVerb(named: $0) }.shuffled()
        } else if let v = TutorBankStore.spanishVerb(named: lemmaFilter) {
            deck = Array(repeating: v, count: 8)
        } else {
            deck = []
        }
        index = 0
        streak = 0
        stage = .gap
        makeItem()
    }

    private func makeItem() {
        guard let v = current else {
            item = nil
            return
        }
        let person = SpanishVerbPatterns.drillPersons.randomElement() ?? .yo
        let tense: SpanishVerbTense = stage == .produce ? .preterite : .present
        switch stage {
        case .gap:
            item = SpanishVerbPatterns.fillGap(verb: v, person: person, tense: tense, siteTopic: "Viaje")
        case .translate:
            let form = v.form(person: person, tense: tense)
            item = GrammarAssignment(
                kind: "es_ladder_tr",
                promptEN: "\(person.title) · \(v.ru) · \(tense.titleRU)",
                promptRU: "Напиши форму глагола \(v.lemma).",
                expected: [form, "\(person.pronoun) \(form)"],
                siteTopic: "Viaje",
                verbLemma: v.lemma,
                tense: tense == .present ? .present : .past,
                speechAct: .statement
            )
        case .produce:
            item = SpanishVerbPatterns.tenseShift(verb: v, person: person, target: .preterite, siteTopic: "Viaje")
        }
        answer = ""
        feedback = nil
        revealed = false
    }

    private func check() {
        NavChrome.dismissKeyboard()
        guard let item else { return }
        revealed = true
        if item.matches(answer) {
            feedback = "Ок"
            streak += 1
            if streak >= 3, stage != .produce {
                stage = Stage(rawValue: stage.rawValue + 1) ?? .produce
                streak = 0
            }
        } else {
            feedback = "Сверь с ответом"
            streak = 0
        }
    }

    private func advance() {
        if index + 1 >= deck.count {
            index = 0
            deck.shuffle()
        } else {
            index += 1
        }
        makeItem()
    }
}
