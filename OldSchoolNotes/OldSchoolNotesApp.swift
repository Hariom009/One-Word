import SwiftData
import SwiftUI

@main
struct OldSchoolNotesApp: App {
    var body: some Scene {
        // One window, so ⌘N is free to mean "new note".
        Window("OldSchool Notes", id: "main") {
            ContentView()
        }
        .modelContainer(for: Note.self)
    }
}

@Model
final class Note {
    var text = ""
    var created = Date.now

    init() {}

    /// The first line with anything on it, as the sidebar shows it.
    var title: String {
        text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? "New Note"
    }
}
