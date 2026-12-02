import SwiftUI

/// España stand-in for «Phrasal · предложение»: gap-fill conjugated form in a travel sentence.
struct TutorSpanishSentenceView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var items: [GrammarAssignment] = []
    @State private var index = 0
    @State private var answer = ""
    @State private var feedback: String?
    @State private var revealed = false
    @State private var finished = false
    @State private var topic = "Aeropuerto"

    private let topics = ["Aeropuerto", "Hostel", "Café", "Transporte"]

    private var current: GrammarAssignment? {
        guard items.indices.contains(index) else { return nil }
        return items[index]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if finished {
                    Text("Набор готов").font(.title2.weight(.bold))
                    Button("Ещё набор") { rebuild() }
                        .buttonStyle(.borderedProminent)
                    Button("К упражнениям") { dismiss() }
                        .buttonStyle(.bordered)
                } else {
                    Picker("Тема", selection: $topic) {
                        ForEach(topics, id: \.self) { Text($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: topic) { _, _ in rebuild() }

                    Text("\(min(index + 1, max(items.count, 1))) / \(max(items.count, 1))")
                        .font(.headline)

                    if let c = current {
                        Text(c.promptEN)
                            .font(.title3.weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)
                        Text(c.promptRU)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        TextField("Форма глагола", text: $answer)
                            .textFieldStyle(.roundedBorder)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()

                        if let feedback {
                            Text(feedback).font(.headline)
                                .foregroundStyle(revealed && !(current?.matches(answer) ?? false) ? .orange : .green)
                        }
                        if revealed {
                            Text("Ответ: \(c.expected.first ?? "—")")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        HStack {
                            Button("Проверить") { check() }
                                .buttonStyle(.borderedProminent)
                            if revealed {
                                Button(index + 1 >= items.count ? "Готово" : "Дальше") { next() }
                            }
                        }
                    } else {
                        Text("Нет заданий — проверь verbs_spain_v1")
                            .foregroundStyle(.secondary)
                        Button("Обновить") { rebuild() }
                    }
                }
            }
            .padding(16)
            .onTapGesture { NavChrome.dismissKeyboard() }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Глагол · предложение")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Новый") { rebuild() }
            }
        }
        .onAppear {
            TutorBankStore.setMode(.spain)
            rebuild()
        }
    }

    private func rebuild() {
        TutorBankStore.setMode(.spain)
        finished = false
        let verbs = TutorBankStore.spainCoreLemmas.compactMap { TutorBankStore.spanishVerb(named: $0) }
        let persons = SpanishVerbPatterns.drillPersons
        items = (0..<8).compactMap { i in
            guard !verbs.isEmpty else { return nil }
            let v = verbs[i % verbs.count]
            let p = persons[i % persons.count]
            let t: SpanishVerbTense = i % 3 == 2 ? .preterite : .present
            return SpanishVerbPatterns.sentenceGap(verb: v, person: p, tense: t, siteTopic: topic)
        }
        index = 0
        answer = ""
        feedback = nil
        revealed = false
    }

    private func check() {
        NavChrome.dismissKeyboard()
        guard let c = current else { return }
        revealed = true
        feedback = c.matches(answer) ? "Ок" : "Сверь с ответом"
    }

    private func next() {
        if index + 1 >= items.count {
            finished = true
            return
        }
        index += 1
        answer = ""
        feedback = nil
        revealed = false
    }
}
