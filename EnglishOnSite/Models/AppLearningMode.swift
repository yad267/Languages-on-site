import Foundation
import SwiftUI

/// Top-level app track: On site / Regular English / Spain travel (shared across tabs).
enum AppLearningMode: String, CaseIterable, Identifiable, Hashable {
    case onSite
    case regular
    case spain

    var id: String { rawValue }

    /// Full name (nav title / memory).
    var title: String {
        switch self {
        case .onSite: return "Language on Site"
        case .regular: return "Regular Language"
        case .spain: return "España · поездка"
        }
    }

    /// Short label for segmented pickers (all tabs).
    var pickerLabel: String {
        switch self {
        case .onSite: return "On-site"
        case .regular: return "Regular"
        case .spain: return "España"
        }
    }

    var blurbRU: String {
        switch self {
        case .onSite:
            return "Language on Site · объект / стройка / CCTV"
        case .regular:
            return "Regular Language · быт, еда, поездки, dating…"
        case .spain:
            return "España · аэропорт, хостел, документы, еда, город (ES↔RU)"
        }
    }

    /// Foreign language label in player / listen buttons.
    var foreignShortCode: String {
        switch self {
        case .onSite, .regular: return "EN"
        case .spain: return "ES"
        }
    }

    var prefersSpanishForeign: Bool { self == .spain }

    var tutorMode: TutorContentMode {
        switch self {
        case .onSite: return .site
        case .regular: return .general
        case .spain: return .spain
        }
    }

    static func from(tutor mode: TutorContentMode) -> AppLearningMode {
        switch mode {
        case .site: return .onSite
        case .general: return .regular
        case .spain: return .spain
        }
    }
}

/// Uniform On-site | Regular | España switch — same control on Уроки / Фразовые / Мои фразы / Репетитор.
struct LearningModePicker: View {
    @Binding var mode: AppLearningMode
    var showsBlurb: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("Режим", selection: $mode) {
                ForEach(AppLearningMode.allCases) { m in
                    Text(m.pickerLabel).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("On-site, Regular English или España")

            if showsBlurb {
                Text(mode.blurbRU)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
