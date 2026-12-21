import SwiftUI

/// Уроки only: Onsite Language | Regular Language → subsections → 10–15 lessons.
/// Does not own other tabs.
struct HomeView: View {
    @Environment(AppSettings.self) private var settings
    @Bindable var repository: LessonRepository
    @Binding var path: NavigationPath
    @Binding var showCreateLesson: Bool

    private var mode: AppLearningMode { settings.learningMode }

    private var userDialogues: [Lesson] {
        repository.lessons.filter {
            $0.tags.contains("general") || $0.createdBy == "user_gemini_general"
        }
    }

    var body: some View {
        List {
            Section {
                LearningModePicker(mode: Bindable(settings).learningMode)
            } header: {
                Text("Уроки")
            }

            switch mode {
            case .onSite:
                Group {
                    levelSections(track: .onSite, title: "Уровни · Onsite")
                    onsiteSections
                }
            case .regular:
                Group {
                    levelSections(track: .regular, title: "Уровни · Regular")
                    regularSections
                }
            case .spain:
                Group {
                    levelSections(track: .spain, title: "Уровни · España")
                    spainSections
                }
            }
        }
        .listStyle(.insetGrouped)
        .contentMargins(.bottom, 12, for: .scrollContent)
        .safeAreaPadding(.bottom, 8)
        .navigationTitle(mode.title)
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            repository.reload()
            TutorBankStore.setMode(mode.tutorMode)
        }
        .onChange(of: settings.learningMode) { _, newMode in
            TutorBankStore.setMode(newMode.tutorMode)
            // Translator sync owned by ContentView (España ↔ EN bidirectional).
        }
    }

    @ViewBuilder
    private var onsiteSections: some View {
        Section("Разделы · Onsite") {
            ForEach(SectionLessonStore.sections(track: .onSite)) { sec in
                NavigationLink {
                    SectionLessonsListView(track: .onSite, section: sec)
                } label: {
                    sectionLabel(sec)
                }
            }
        }

        Section {
            Button {
                showCreateLesson = true
            } label: {
                Label("Новый урок · объект (Gemini)", systemImage: "plus.circle.fill")
            }
        }
    }

    @ViewBuilder
    private var regularSections: some View {
        Section("Разделы · Regular") {
            ForEach(SectionLessonStore.sections(track: .regular)) { sec in
                NavigationLink {
                    SectionLessonsListView(track: .regular, section: sec)
                } label: {
                    sectionLabel(sec)
                }
            }
        }

        Section("Своя тема") {
            NavigationLink {
                RegularLanguageRequestView(preferredLevel: .a2) { lessons in
                    repository.reload()
                    if let first = lessons.first {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            path.append(first)
                        }
                    }
                }
            } label: {
                Label("Голос или текст → до 10 диалогов", systemImage: "mic.badge.plus")
            }
            Text("Пример: «I want dating dialogues».")
                .font(.caption)
                .foregroundStyle(.secondary)
        }

        if !userDialogues.isEmpty {
            Section("Мои собранные диалоги") {
                ForEach(userDialogues) { lesson in
                    NavigationLink(value: lesson) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(lesson.titleRu).font(.headline)
                            Text(lesson.sceneRu)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func levelSections(track: AppLearningMode, title: String) -> some View {
        let levels = SectionLessonStore.levels(track: track)
        if !levels.isEmpty {
            Section(title) {
                ForEach(levels) { level in
                    NavigationLink {
                        LevelSectionsListView(track: track, level: level)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(level.titleRU).font(.headline)
                            Text(level.blurbRU)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var spainSections: some View {
        Section("Разделы · España · Валенсия") {
            ForEach(SectionLessonStore.sections(track: .spain)) { sec in
                NavigationLink {
                    SectionLessonsListView(track: .spain, section: sec)
                } label: {
                    sectionLabel(sec)
                }
            }
        }

        Section {
            Text("ES в поле фразы, RU рядом. Аэропорт, хостел, документы, еда, город, помощь — под поездку 11–14 дек.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func sectionLabel(_ sec: LessonSectionInfo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(sec.titleRu).font(.headline)
            Text(sec.titleEn)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("\(sec.lessonCount) уроков")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 2)
    }
}

struct LevelSectionsListView: View {
    let track: AppLearningMode
    let level: CEFRLevel

    private var sections: [LessonSectionInfo] {
        SectionLessonStore.sections(track: track).filter {
            SectionLessonStore.lessonCount(sectionId: $0.id, track: track, level: level) > 0
        }
    }

    var body: some View {
        List {
            Section {
                Text(level.blurbRU)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Section("Разделы · \(level.rawValue)") {
                ForEach(sections) { sec in
                    NavigationLink {
                        SectionLessonsListView(track: track, section: sec, level: level)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(sec.titleRu).font(.headline)
                            Text(sec.titleEn)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("\(SectionLessonStore.lessonCount(sectionId: sec.id, track: track, level: level)) уроков")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(level.titleRU)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct SectionLessonsListView: View {
    let track: AppLearningMode
    let section: LessonSectionInfo
    var level: CEFRLevel? = nil

    private var lessons: [Lesson] {
        SectionLessonStore.lessons(sectionId: section.id, track: track, level: level)
    }

    var body: some View {
        List {
            Section {
                Text(sectionTrackHint(track))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Section("Уроки · \(lessons.count)") {
                ForEach(lessons) { lesson in
                    // Destination link (not value:/path): section was pushed with
                    // NavigationLink { … }, so value-based Lesson pushes bounce back
                    // to this menu instead of opening PlayerView.
                    NavigationLink {
                        PlayerView(lesson: lesson)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(lesson.titleRu).font(.headline)
                            if let en = lesson.titleEn {
                                Text(en).font(.caption).foregroundStyle(.secondary)
                            }
                            Text(lesson.sceneRu)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .lineLimit(2)
                            if let level = CEFRLevel.allCases.first(where: { lesson.tags.contains($0.rawValue) }) {
                                Text(level.rawValue)
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.secondary)
                            }
                            if let first = lesson.lines.first?.en, !first.isEmpty {
                                Text(first)
                                    .font(.caption2)
                                    .foregroundStyle(.quaternary)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .contentMargins(.bottom, 12, for: .scrollContent)
        .safeAreaPadding(.bottom, 8)
        .navigationTitle(section.titleRu)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sectionTrackHint(_ track: AppLearningMode) -> String {
        switch track {
        case .onSite: return "Onsite · только этот раздел"
        case .regular: return "Regular · только этот раздел"
        case .spain: return "España · ES↔RU · только этот раздел"
        }
    }
}
