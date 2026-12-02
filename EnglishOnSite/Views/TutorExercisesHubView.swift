import SwiftUI

/// Меню упражнений B1–B4 + поиск phrasal + словарь / глаголы.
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
                        isSpain ? "Фраза ES + RU · STT ≥75%" : "Фраза EN + RU · STT ≥75%",
                        "mic.fill"
                    )
                }
                if !isSpain {
                    NavigationLink {
                        TutorWriteDrillView(contentMode: contentMode)
                    } label: {
                        label("Писать в телефоне", "Gap / translate / transform", "keyboard")
                    }
                }
                NavigationLink {
                    if isSpain {
                        TutorPairsView(mode: .phrasal, seedPhrasals: Array(TutorBankStore.spainPhrasePairs().shuffled().prefix(15)))
                    } else {
                        TutorPairsChooserView()
                    }
                } label: {
                    label(
                        "Пары",
                        isSpain ? "ES↔RU из SpainPhraseBank" : "Phrasal или Наоборот",
                        "rectangle.on.rectangle.angled"
                    )
                }
                if !isSpain {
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
            if !isSpain {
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
            } else {
                Section {
                    Text("España: Говорить и Пары на ES. EN phrasal / глаголы скрыты, чтобы не смешивать языки.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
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

/// Репетитор → Пары: only phrasal + flipped sides (no opposites).
/// Same Смешанный / get·take·put… chips and put 1 / put 2 pages as tab «Фразовые».
struct RepeaterPairsChooserView: View {
    @Environment(AppSettings.self) private var settings

    private var isSpain: Bool { settings.learningMode == .spain }

    var body: some View {
        List {
            if isSpain {
                NavigationLink {
                    TutorPairsView(
                        mode: .phrasal,
                        seedPhrasals: Array(TutorBankStore.spainPhrasePairs().shuffled().prefix(15))
                    )
                } label: {
                    Label("Фразы ES↔RU", systemImage: "arrow.left.arrow.right")
                }
                NavigationLink {
                    SpainPhrasePracticeView()
                } label: {
                    Label("Банк España · слушать", systemImage: "speaker.wave.2")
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
