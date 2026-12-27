//
//  Level.swift
//  OneWord
//
//  Where a new reader starts. The welcome screen shows a few words, asks which ones you
//  know, and opens the dictionary that should still stretch you.
//
//  ponytail: a level IS one of the books, not a word set of its own. Changing it later is
//  picking another book on the shelf, so there is no level to store or keep in step.
//

import Foundation

enum Level: String, CaseIterable, Identifiable {
    case everyday, curious, advanced

    var id: Self { self }

    /// Easiest to hardest, so how many you know says roughly where you stop.
    static let probes = ["reluctant", "candid", "gregarious", "insatiable", "apocryphal", "synecdoche"]

    static func suggested(known: Int) -> Level {
        switch known {
        case ..<3: .everyday
        case 3...4: .curious
        default: .advanced
        }
    }

    var title: String { rawValue.capitalized }

    /// Through Shelves, so a release that hides a book can't start anyone on it.
    var book: Wordbook {
        let id = switch self {
        case .everyday: Wordbook.everydayEnglish.id
        case .curious: Wordbook.idioms.id
        case .advanced: Wordbook.classical.id
        }
        return .named(Shelves.resolve(id))
    }

    /// The Hindi line used to be on for everyone, readable or not. It starts on for a
    /// device set to Hindi or to India; the welcome screen shows the switch either way.
    static var startsWithHindi: Bool {
        Locale.preferredLanguages.contains { $0.hasPrefix("hi") } || Locale.current.region == .india
    }
}
