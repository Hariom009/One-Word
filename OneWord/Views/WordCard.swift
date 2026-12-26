//
//  WordCard.swift
//  OneWord
//
//  A word as a picture to send: the headword, what it means, its sentence, and where it
//  came from. Drawn only once the share sheet asks for it, so a button on every word
//  costs nothing until it's pressed.
//

import SwiftUI
import UniformTypeIdentifiers   // .png

/// What the share sheet is handed. `nonisolated`: it asks for the picture off the main actor.
nonisolated struct WordCard: Transferable {
    let word: Word
    /// The reader's own look, so what they send matches what they were reading.
    let dark: Bool
    let doodle: DoodleTheme

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { try await $0.png() }
            .suggestedFileName { "\($0.word.term).png" }
    }

    @MainActor func png() throws -> Data {
        let renderer = ImageRenderer(content: WordCardView(word: word, t: .of(dark ? .dark : .light, doodle),
                                                           doodle: doodle))
        renderer.scale = 3   // 1080 wide
        let data = NSMutableData()
        guard let image = renderer.cgImage,
              let out = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(out, image, nil)
        guard CGImageDestinationFinalize(out) else { throw CocoaError(.fileWriteUnknown) }
        return data as Data
    }
}

/// The share button, wherever a word shows. Absent for an empty shelf's placeholder and for
/// a word with no meaning on file: there'd be nothing on the card.
struct ShareWordButton: View {
    let word: Word
    @Environment(\.colorScheme) private var scheme
    @Environment(\.doodle) private var doodle

    var body: some View {
        if word.term != SavedWords.placeholder.term, !word.definition.isEmpty {
            ShareLink(item: WordCard(word: word, dark: scheme == .dark, doodle: doodle),
                      message: Text("\(word.term): \(word.definition)\n\(Sharing.link.absoluteString)"),
                      preview: SharePreview(word.term)) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .help("Share \(word.term)")
        }
    }
}

private struct WordCardView: View {
    let word: Word
    let t: Theme
    let doodle: DoodleTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(word.term)
                .font(doodle.face(46))
                .tracking(doodle.tracking(46))
                .foregroundStyle(t.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.5)
            Text(word.partOfSpeech)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(t.muted)
                .padding(.top, 6)
            Text(word.definition)
                .font(.system(size: 18))
                .lineSpacing(3)
                .foregroundStyle(t.definition)
                .lineLimit(6)
                .minimumScaleFactor(0.7)
                .padding(.top, 22)
            if !word.example.isEmpty {
                Text("\u{201C}\(word.example)\u{201D}")
                    .font(doodle.face(17).italic())
                    .lineSpacing(3)
                    .foregroundStyle(t.example)
                    .lineLimit(5)
                    .minimumScaleFactor(0.7)
                    .padding(.top, 18)
            }
            Spacer(minLength: 20)
            HStack {
                Text("One Word").font(doodle.face(15)).foregroundStyle(t.ink)
                Spacer()
                Text(Sharing.link.host() ?? "").font(.system(size: 11)).foregroundStyle(t.muted)
            }
        }
        .padding(30)
        .frame(width: 360, height: 450, alignment: .topLeading)
        .background(t.background)
    }
}

#Preview {
    WordCardView(word: Word(term: "apocryphal", partOfSpeech: "adjective", hindi: "",
                            definition: "widely told and repeated but probably untrue",
                            example: "The story of the founder coding the app in a single night is apocryphal."),
                 t: .light, doodle: .off)
}
