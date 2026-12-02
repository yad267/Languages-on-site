import SwiftUI

/// Меню упражнений B1–B4 + поиск phrasal + словарь / глаголы.
/// España: same layout as EN, but conjugation drills replace phrasal verbs.
struct TutorExercisesHubView: View {
    var contentMode: TutorContentMode = .site

    private var isSpain: Bool { contentMode == .spain }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    TutorSpeakDrillView(contentMode: contentMode)
                } label: {
                    label(
                        isSpain ? "Говорить · ES" : "Говорить",
                        isSpain ? "Спряжение + фразы · STT ≥75%" : "Фраза EN + RU · STT ≥75%",
                        "mic.fill"
                    )
                }
                NavigationLink {
                    TutorWriteDrillView(contentMode: contentMode)
                } label: {
                    label(
                        isSpain ? "Писать · спряжение" : "Писать в телефоне",
                        isSpain ? "Gap / лицо / время / negativo" : "Gap / translate / transform",
                        "keyboard"
                    )
                }
                NavigationLink {
                    if isSpain {
                        TutorPairsView(
                            mode: .phrasal,
                            seedPhrasals: Array(TutorBankStore.spainConjugationPairs().shuffled().prefix(15))
                        )
                    } else {
                        TutorPairsChooserView()
                    }
                } label: {
                    label(
                        "Пары",
                        isSpain ? "Форма ↔ лицо·infinitivo (не phrasal)" : "Phrasal или Наоборот",
                        "rectangle.on.rectangle.angled"
                    )
                }
                if isSpain {
                    NavigationLink {
                        TutorSpanishSentenceView()
                    } label: {
                        label(
                            "Глагол · предложение",
                            "Вставь форму ser/estar/tener…",
                            "text.badge.plus"
                        )
                    }
                    NavigationLink {
                        TutorSpanishLadderView()
                    } label: {
                        label(
                            "Глагол · лесенка",
                            "Спряжение → перевод → своя форма",
                            "stairs"
                        )
                    }
                    NavigationLink {
                        TutorVerbFormsView(contentMode: contentMode)
                    } label: {
                        label(
                            "Спряжение",
                            "ser / estar / tener · presente & pretérito",
                            "textformat.abc"
                        )
                    }
                } else {
                    NavigationLink {
                        TutorPhrasalSentenceView(contentMode: contentMode)
                    } label: {
                        label(
                            "Phrasal · предложение",
                            "Глагол → вставь в предложение",
                            "text.badge.plus"
                        )
                    }
                    NavigationLink {
                        TutorPhrasalLadderView(contentMode: contentMode)
                    } label: {
                        label(
                            "Phrasal · лесенка",
                            "Пропуск → перевод → своё · тап = слушать",
                            "stairs"
                        )
                    }
                    NavigationLink {
                        TutorVerbFormsView(contentMode: contentMode)
                    } label: {
                        label("Формы глагола", contentMode == .site
                             ? "need / put / sign · GrammarPatterns"
                             : "take / get / make · GrammarPatterns", "textformat.abc")
                    }
                }
            }
            if isSpain {
                Section {
                    NavigationLink {
                        TutorSpanishVerbBankView()
                    } label: {
                        label("Глаголы ES", "Банк спряжений ser/estar/tener…", "plus.circle")
                    }
                    NavigationLink {
                        SpainPhrasePracticeView()
                    } label: {
                        label("Фразы España · слушать", "Travel bank (не phrasal)", "speaker.wave.2")
                    }
                } header: {
                    Text(contentMode.titleRU)
                }
            } else {
                Section {
                    NavigationLink {
                        TutorPhrasalSearchView()
                    } label: {
                        label(
                            "Phrasal поиск",
                            "take → все take… · Погнал",
                            "magnifyingglass"
                        )
                    }
                    NavigationLink {
                        SiteTutorLegacyView()
                    } label: {
                        label("Словарь phrasal", "Старый разбор суржик → примеры", "book")
                    }
                    NavigationLink {
                        TutorVerbBankView()
                    } label: {
                        label("Глаголы", "Банк + Add lemma", "plus.circle")
                    }
                } header: {
                    Text(contentMode.titleRU)
                }
            }
        }
        .navigationTitle("Упражнения")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { TutorBankStore.setMode(contentMode) }
    }

    private func label(_ title: String, _ sub: String, _ icon: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(sub).font(.caption).foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: icon)
        }
    }
}

/// Упражнения → Пары: phrasal matching + opposites (label «Наоборот»).
/// Phrasal path uses same verb chips + paging as tab «Фразовые».
struct TutorPairsChooserView: View {
    var body: some View {
        List {
            NavigationLink {
                PhrasalHubView(
                    embedded: true,
                    navigationTitleText: "Phrasal verbs",
                    sidesReversed: false
                )
            } label: {
                Label("Phrasal verbs", systemImage: "arrow.left.arrow.right")
            }
            NavigationLink {
                TutorPairsView(mode: .opposites)
            } label: {
                Label("Наоборот", systemImage: "arrow.triangle.2.circlepath")
            }
        }
        .navigationTitle("Пары")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Репетитор → Пары: EN phrasal / España conjugation (no Spanish phrasals).
struct RepeaterPairsChooserView: View {
    @Environment(AppSettings.self) private var settings

    private var isSpain: Bool { settings.learningMode == .spain }

    var body: some View {
        List {
            if isSpain {
                NavigationLink {
                    TutorPairsView(
                        mode: .phrasal,
                        seedPhrasals: Array(TutorBankStore.spainConjugationPairs().shuffled().prefix(15))
                    )
                } label: {
                    Label("Спряжение · пары", systemImage: "arrow.left.arrow.right")
                }
                NavigationLink {
                    SpainPhrasePracticeView()
                } label: {
                    Label("Фразы España · слушать", systemImage: "speaker.wave.2")
                }
            } else {
                NavigationLink {
                    PhrasalHubView(
                        embedded: true,
                        navigationTitleText: "Пары",
                        sidesReversed: false
                    )
                } label: {
                    Label("Фразовые глаголы", systemImage: "arrow.left.arrow.right")
                }
                NavigationLink {
                    PhrasalHubView(
                        embedded: true,
                        navigationTitleText: "Наоборот",
                        sidesReversed: true
                    )
                } label: {
                    Label("Наоборот", systemImage: "arrow.left.arrow.right.circle")
                }
            }
        }
        .navigationTitle("Пары")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            TutorBankStore.setMode(settings.learningMode.tutorMode)
            if !isSpain {
                TutorBankStore.primePairsPhrasals()
            }
        }
    }
}

/// Read-only ES conjugation bank (España stand-in for TutorVerbBankView).
struct TutorSpanishVerbBankView: View {
    @State private var verbs: [SpanishVerbEntry] = []

    var body: some View {
        List {
            Section("Банк (\(verbs.count))") {
                ForEach(verbs) { v in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(v.lemma) · \(v.type)")
                            .font(.headline)
                        Text("yo \(v.yo) · tú \(v.tu) · él \(v.el)")
                            .font(.subheadline)
                        Text("pret: \(v.pretYo) / \(v.pretTu) / \(v.pretEl) · pp \(v.pp)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(v.ru).font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .navigationTitle("Глаголы ES")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            TutorBankStore.setMode(.spain)
            verbs = TutorBankStore.spanishVerbs.sorted { $0.lemma < $1.lemma }
        }
    }
}
