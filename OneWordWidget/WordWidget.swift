//
//  WordWidget.swift
//  OneWordWidget
//
//  The widget definition + the extension's @main entry point.
//  The dictionary is chosen per-widget in the Edit UI (long-press → Edit Widget)
//  via an App Intent configuration — no App Group needed, so it works without any
//  provisioning of the widget's app id.
//

import WidgetKit
import SwiftUI
import AppIntents

/// Dictionaries offered in the widget's Edit menu. `.followApp` (the default) tracks
/// the dictionary picked in the app's Settings (shared via the App Group); the rest
/// pin the widget to a specific dictionary regardless of the app.
enum WidgetDictionary: String, AppEnum {
    case followApp, words, emotions, philosophy, startup, idioms, classical, sanskrit

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Dictionary"
    // ponytail: mirrors Wordbook.all by hand — a literal is all AppIntents accepts here.
    // Cats & Dogs (pets) and Picture Book are app-only and left out on purpose: a widget
    // can't play the sound, and the photos ship in the app bundle only.
    static var caseDisplayRepresentations: [WidgetDictionary: DisplayRepresentation] = [
        .followApp:   "Follow App Settings",
        .words:       "Everyday English",
        .emotions:    "Emotions",
        .philosophy:  "Philosophy",
        .startup:     "Corporate Slang",
        .idioms:      "Idioms",
        .classical:   "Classical English",
        .sanskrit:    "Sanskrit",
    ]

    /// Bundled JSON resource name (`<resource>.json`). `.followApp` resolves at read
    /// time from the App Group so it mirrors the app's current Settings choice.
    var resource: String {
        let picked = self == .followApp ? AppGroup.dictionaryID : rawValue
        // A shelf this build hides (Shelves.json) shows Everyday English.
        let id = picked == SavedWords.resource ? picked : Shelves.resolve(picked)
        // App-only books: Follow App Settings shows Everyday English while one is the app's pick.
        return id == "pets" || id == "pictures" ? "words" : id
    }
}

/// What the Edit menu lists: Follow App Settings, and only the shelves this build shows
/// (Shelves.json). The enum keeps every case so a widget set to a now-hidden shelf still
/// decodes; `resource` turns that pick into Everyday English.
struct VisibleDictionaries: DynamicOptionsProvider {
    func results() async throws -> [WidgetDictionary] {
        WidgetDictionary.allCases.filter { $0 == .followApp || Shelves.isVisible($0.rawValue) }
    }
}

/// The widget's configuration: which dictionary to show. Editable per widget.
struct SelectDictionaryIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Dictionary"
    static var description = IntentDescription("Choose which dictionary the widget shows.")

    @Parameter(title: "Dictionary", default: .followApp, optionsProvider: VisibleDictionaries())
    var dictionary: WidgetDictionary
}

struct WordWidget: Widget {
    let kind = "WordWidget"

    /// The iPhone adds its Lock Screen. No circle: a word doesn't fit in one.
    private static var families: [WidgetFamily] {
        #if os(iOS)
        [.systemSmall, .systemMedium, .systemLarge, .accessoryRectangular, .accessoryInline]
        #else
        [.systemSmall, .systemMedium, .systemLarge]
        #endif
    }

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectDictionaryIntent.self, provider: WordTimelineProvider()) { entry in
            WordWidgetView(entry: entry)
        }
        .configurationDisplayName("Word of the Day")
        .description("Pick a dictionary; a new word every day.")
        .supportedFamilies(Self.families)
        .contentMarginsDisabled()   // the view supplies the design's own padding (16/17/26)
    }
}

// NOTE: the widget wizard generates its own `@main ...WidgetBundle` — delete that
// generated file so there is exactly ONE @main in the widget target.
@main
struct OneWordWidgetBundle: WidgetBundle {
    var body: some Widget {
        WordWidget()
    }
}

#Preview(as: .systemMedium) {
    WordWidget()
} timeline: {
    WordEntry(
        date: .now,
        word: Word(
            term: "petrichor",
            partOfSpeech: "noun",
            hindi: "बारिश के बाद सूखी ज़मीन पर पड़ने वाली सुखद मिट्टी जैसी महक",
            definition: "The pleasant, earthy smell after rain falls on dry ground.",
            example: "The first storm of autumn filled the air with petrichor."
        )
    )
}
