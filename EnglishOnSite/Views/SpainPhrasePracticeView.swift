import SwiftUI

/// España track replacement for EN phrasal pairs: browse ES↔RU bank + ElevenLabs ES TTS.
struct SpainPhrasePracticeView: View {
    @Environment(AppSettings.self) private var settings
    @State private var speaker: SpeechSpeaker?
    @State private var tagFilter: String = "all"

    private var phrases: [SitePhrase] { PhraseBank.spainAll() }

    private var tags: [String] {
        let set = Set(phrases.map(\.tag).filter { !$0.isEmpty })
        return ["all"] + set.sorted()
    }

    private var filtered: [SitePhrase] {
        guard tagFilter != "all" else { return phrases }
        return phrases.filter { $0.tag == tagFilter }
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(tags, id: \.self) { tag in
                        Button {
                            tagFilter = tag
                        } label: {
                            Text(tag == "all" ? "Все" : tag)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    tagFilter == tag
                                        ? Color.accentColor.opacity(0.2)
                                        : Color.secondary.opacity(0.12),
                                    in: Capsule()
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }

            Text("\(filtered.count) фраз · ▶ ES (LatAm)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 4)

            List {
                ForEach(filtered) { p in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(p.en)
                            .font(.body.weight(.semibold))
                        Text(p.ru)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if !p.tipRu.isEmpty {
                            Text(p.tipRu)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                        Button("▶ ES") {
                            speaker?.updateSettings(settings)
                            speaker?.speakEN(p.en)
                        }
                        .buttonStyle(.borderedProminent)
                        .font(.subheadline.weight(.semibold))
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
        }
        .onAppear { speaker = SpeechSpeaker(settings: settings) }
        .onDisappear { speaker?.stop() }
    }
}
