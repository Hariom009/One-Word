//
//  AddWordViewModel.swift
//  OneWord
//
//  Behind the collection's plus button: takes a photo's bytes, reads the words out of
//  it on the device (Vision), and holds which one you picked. The photo is never kept.
//

import CoreText
import Foundation
import Observation
import ImageIO
import Vision

@Observable
final class AddWordViewModel {
    enum Phase: Equatable {
        case waiting            // no photo yet
        case reading
        case found([String])    // empty when the photo had no words in it
    }

    private(set) var phase: Phase = .waiting
    /// The word you're about to collect.
    var picked: String?

    /// Nil data is a photo that couldn't be opened, which reads the same as one with no words.
    func read(_ photo: Data?) async {
        phase = .reading
        picked = nil
        let words = await Task.detached(priority: .userInitiated) {
            photo.map(Self.words(in:)) ?? []
        }.value
        phase = .found(words)
        // One word in the photo is the word you meant.
        if words.count == 1 { picked = words[0] }
    }

    /// Vision builds its text model the first time an app ever reads a photo, which can take
    /// most of a minute; after that it's a fraction of a second. Called as the add screen
    /// opens, so that runs while you're lining up the shot. It has to be a picture of a
    /// word: a blank one never reaches the half of the model that reads.
    nonisolated static func warmUp() {
        guard let page = CGContext(data: nil, width: 400, height: 120, bitsPerComponent: 8, bytesPerRow: 0,
                                   space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return }
        page.setFillColor(gray: 1, alpha: 1)
        page.fill(CGRect(x: 0, y: 0, width: 400, height: 120))
        page.setFillColor(gray: 0, alpha: 1)
        page.textPosition = CGPoint(x: 40, y: 40)
        let text = NSAttributedString(string: "one word", attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica" as CFString, 60, nil)])
        CTLineDraw(CTLineCreateWithAttributedString(text), page)
        if let image = page.makeImage() { _ = lines(in: image) }
    }

    func retake() {
        phase = .waiting
        picked = nil
    }

    /// Every different word in a photo, in reading order.
    nonisolated static func words(in photo: Data) -> [String] {
        guard let source = CGImageSourceCreateWithData(photo as CFData, nil),
              // Turned upright, and capped: a 48MP page reads no better than this.
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                  kCGImageSourceCreateThumbnailFromImageAlways: true,
                  kCGImageSourceCreateThumbnailWithTransform: true,
                  kCGImageSourceThumbnailMaxPixelSize: 3000,
              ] as CFDictionary)
        else { return [] }

        return split(lines(in: image))
    }

    nonisolated static func lines(in image: CGImage) -> [String] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        try? VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
    }

    /// Lines of text to single words, cleaned the way a Services catch is, each once.
    /// ponytail: a word hyphenated across two lines comes out as two halves.
    nonisolated static func split(_ lines: [String]) -> [String] {
        var seen = Set<String>()
        return lines
            .flatMap { $0.split { $0.isWhitespace || "\u{2014}\u{2013}/|".contains($0) } }
            .compactMap { SavedWords.normalize(String($0)) }
            .filter { $0.count > 1 && $0.contains(where: \.isLetter) && seen.insert($0).inserted }
    }
}
