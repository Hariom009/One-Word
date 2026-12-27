import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Note.created, order: .reverse) private var notes: [Note]
    @State private var selection: Note?
    @State private var confirmingDelete = false

    var body: some View {
        NavigationSplitView {
            List(notes, selection: $selection) { note in
                VStack(alignment: .leading) {
                    Text(note.title).lineLimit(1)
                    Text(note.created, format: .dateTime.day().month().year())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .tag(note)
            }
            .onDeleteCommand { confirmingDelete = selection != nil }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            if let selection {
                NoteEditor(note: selection).id(selection.persistentModelID)
            } else {
                ContentUnavailableView("No Note Selected", systemImage: "note.text")
            }
        }
        .toolbar {
            Button("New Note", systemImage: "square.and.pencil", action: addNote)
                .keyboardShortcut("n")
            Button("Delete Note", systemImage: "trash") { confirmingDelete = true }
                .disabled(selection == nil)
        }
        .confirmationDialog("Delete this note?", isPresented: $confirmingDelete) {
            Button("Delete", role: .destructive, action: deleteSelection)
        } message: {
            Text("This can't be undone.")
        }
        // SwiftData autosaves on its own schedule; don't let a quick ⌘Q beat it.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
            try? context.save()
        }
    }

    private func addNote() {
        let note = Note()
        context.insert(note)
        // Saved first so the note's permanent ID exists before anything selects it.
        try? context.save()
        selection = note
    }

    private func deleteSelection() {
        guard let note = selection else { return }
        selection = nil
        context.delete(note)
    }
}

private struct NoteEditor: View {
    @Bindable var note: Note
    @FocusState private var focused: Bool

    var body: some View {
        TextEditor(text: $note.text)
            .font(.body)
            .focused($focused)
            .onAppear { focused = note.text.isEmpty }
            .navigationTitle(note.title)
    }
}
