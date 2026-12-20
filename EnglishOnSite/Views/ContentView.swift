import SwiftUI
import SwiftData

enum LessonsRoute: Hashable {
    case translate
}

private enum AppTab: Int, CaseIterable, Identifiable {
    case lessons = 0
    case phrasals = 1
    case myPhrases = 2
    case tutor = 3
    case settings = 4

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .lessons: return "Уроки"
        case .phrasals: return "Фразовые"
        case .myPhrases: return "Мои фразы"
        case .tutor: return "Репетитор"
        case .settings: return "Настройки"
        }
    }

    var systemImage: String {
        switch self {
        case .lessons: return "list.bullet.rectangle"
        case .phrasals: return "arrow.left.arrow.right"
        case .myPhrases: return "text.book.closed"
        case .tutor: return "bubble.left.and.text.bubble.right"
        case .settings: return "gearshape.fill"
        }
    }
}

struct ContentView: View {
    /// Survives app kill / relaunch — open on the last tab.
    @AppStorage("eos.selectedTab") private var selectedTab = AppTab.lessons.rawValue

    @State private var lessonsPath = NavigationPath()
    @State private var libraryPath = NavigationPath()
    @State private var tutorPath = NavigationPath()
    @State private var settingsPath = NavigationPath()
    @State private var repository = LessonRepository.shared
    @State private var showCreateLesson = false
    @State private var tutorMode: TutorContentMode = .site
    @State private var phrasalMode: TutorContentMode = .site

    private var tab: AppTab {
        AppTab(rawValue: selectedTab) ?? .lessons
    }

    var body: some View {
        VStack(spacing: 0) {
            // Keep every tab's view tree alive so leaving a tab doesn't wipe
            // NavigationStack / lesson / translator state.
            ZStack {
                lessonsRoot
                    .opacity(tab == .lessons ? 1 : 0)
                    .allowsHitTesting(tab == .lessons)
                    .accessibilityHidden(tab != .lessons)

                PhrasalHubView(contentMode: $phrasalMode)
                    .opacity(tab == .phrasals ? 1 : 0)
                    .allowsHitTesting(tab == .phrasals)
                    .accessibilityHidden(tab != .phrasals)

                NavigationStack(path: $libraryPath) {
                    LibraryView()
                }
                .opacity(tab == .myPhrases ? 1 : 0)
                .allowsHitTesting(tab == .myPhrases)
                .accessibilityHidden(tab != .myPhrases)

                SiteTutorView(path: $tutorPath, contentMode: $tutorMode)
                    .opacity(tab == .tutor ? 1 : 0)
                    .allowsHitTesting(tab == .tutor)
                    .accessibilityHidden(tab != .tutor)

                NavigationStack(path: $settingsPath) {
                    SettingsView()
                }
                .opacity(tab == .settings ? 1 : 0)
                .allowsHitTesting(tab == .settings)
                .accessibilityHidden(tab != .settings)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                Divider()
                tabBar
            }
            .background(Color(.secondarySystemBackground))
        }
        .onAppear {
            if AppTab(rawValue: selectedTab) == nil {
                selectedTab = AppTab.lessons.rawValue
            }
        }
        .onChange(of: selectedTab) { _, _ in
            NavChrome.dismissKeyboard()
            // Tab trees stay alive, so a lesson must not keep talking on another tab.
            PhoneLessonRelay.shared.player?.stop()
            ElevenLabsTTS.shared.stop()
        }
        #if DEBUG
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-EOSOpenTutor") {
                selectedTab = AppTab.tutor.rawValue
            } else if args.contains("-EOSOpenPhrasalTab") {
                selectedTab = AppTab.phrasals.rawValue
            } else if args.contains("-EOSOpenMyPhrases") {
                selectedTab = AppTab.myPhrases.rawValue
            }
        }
        #endif
    }

    private var lessonsRoot: some View {
        NavigationStack(path: $lessonsPath) {
            HomeView(
                repository: repository,
                path: $lessonsPath,
                showCreateLesson: $showCreateLesson
            )
            .navigationDestination(for: Lesson.self) { lesson in
                PlayerView(lesson: lesson)
            }
            .navigationDestination(for: LessonsRoute.self) { route in
                switch route {
                case .translate:
                    TranslateView()
                }
            }
            #if DEBUG
            .onAppear {
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-EOSOpenTranslate") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        lessonsPath.append(LessonsRoute.translate)
                    }
                } else if args.contains("-EOSOpenLesson11") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        if let lesson = LessonStore.shared.lessons.first(where: { $0.id == "lesson_1_1_tray_basket" }) {
                            lessonsPath.append(lesson)
                        }
                    }
                } else if args.contains("-EOSOpenLesson") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                        if let lesson = LessonStore.shared.lessons.first {
                            lessonsPath.append(lesson)
                        }
                    }
                }
            }
            #endif
        }
        .sheet(isPresented: $showCreateLesson) {
            CreateLessonView { lesson in
                repository.reload()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    lessonsPath.append(lesson)
                }
            }
            .presentationDragIndicator(.visible)
        }
    }

    private var tabBar: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                Button {
                    selectedTab = item.rawValue
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: item.systemImage)
                            .font(.system(size: 20, weight: .semibold))
                        Text(item.title)
                            .font(.caption2.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
                    .foregroundStyle(tab == item ? Color.accentColor : Color.secondary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppSettings())
        .modelContainer(for: LibraryItem.self, inMemory: true)
}
