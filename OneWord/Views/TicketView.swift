//
//  TicketView.swift
//  OneWord
//
//  One collected word as a paper ticket: the word, the day it was collected, and
//  nothing else written on it. The cut, the paper and the icon all come out of the
//  word's own letters, so a word keeps the same ticket on every device, every launch.
//
//  Tickets and dictionary covers are the only coloured things in the app. The colours
//  don't follow the appearance: a ticket is an object lying on the page, not the page.
//

import SwiftUI

/// Which ticket a word gets.
struct TicketLook {
    enum Cut: CaseIterable { case stub, raffle, stamp, cinema, coupon, tag }

    let cut: Cut
    let paper: Color
    let ink: Color
    let symbol: String

    init(_ term: String) {
        // The stable hash, never `hashValue`: that is reseeded every launch.
        var n = WordProvider.seed(for: term)
        func pick<T>(_ options: [T]) -> T {
            defer { n /= UInt64(options.count) }
            return options[Int(n % UInt64(options.count))]
        }
        cut = pick(Cut.allCases)
        let stock = pick(Self.stocks)
        paper = Color(hex: stock.paper)
        ink = Color(hex: stock.ink)
        symbol = pick(Self.symbols)
    }

    /// The word as it's set on the ticket: one line, or two when that reads bigger. `room` is
    /// how many letters a line of this cut takes before they get small.
    ///
    /// A phrase breaks at a space and a compound at its own hyphen, wherever leaves the two
    /// lines most even. Only a single piece too long for a line is hyphenated.
    /// ponytail: one capitalised word is taken for a German noun; everything else splits as English.
    static func set(_ term: String, room: Int) -> [String] {
        let pieces = term.split { $0 == " " || $0 == "-" }
        // Room to spare, or one word that still fits: leave it whole.
        guard term.count > (pieces.count > 1 ? room * 2 / 3 : room) else { return [term] }

        var breaks: [(first: String, second: String)] = term.indices.dropFirst().compactMap { i in
            switch term[term.index(before: i)] {
            case " ": (String(term[..<term.index(before: i)]), String(term[i...]))
            case "-": (String(term[..<i]), String(term[i...]))
            default: nil
            }
        }
        let german = pieces.count == 1 && term.first?.isUppercase == true
        let speech = Locale(identifier: german ? "de_DE" : "en_US") as CFLocale
        // A piece at a time: handed a whole phrase, this finds only its last word's syllables.
        for piece in pieces where piece.count > room {
            let word = String(piece) as CFString, whole = CFRange(location: 0, length: piece.utf16.count)
            var at = whole.length
            while true {
                at = CFStringGetHyphenationLocationBeforeIndex(word, at, whole, 0, speech, nil)
                guard at > 0 else { break }   // kCFNotFound is -1
                let i = term.utf16.index(piece.startIndex, offsetBy: at)
                breaks.append((term[..<i] + "-", String(term[i...])))
            }
        }
        if breaks.isEmpty {   // no syllables known: down the middle
            let i = term.index(term.startIndex, offsetBy: term.count / 2)
            breaks = [(term[..<i] + "-", String(term[i...]))]
        }
        // A space is the better place to stop, unless a hyphen is a good deal more even.
        func cost(_ b: (first: String, second: String)) -> Int {
            max(b.first.count, b.second.count) + (b.first.hasSuffix("-") ? 3 : 0)
        }
        let best = breaks.min { cost($0) < cost($1) }!
        return [best.first, best.second]
    }

    /// Card stock and the ink printed on it. Every pair clears 4.5:1 — the date is small.
    static let stocks: [(paper: UInt, ink: UInt)] = [
        (0xF2B632, 0x3A1D00),   // marigold
        (0xB93420, 0xFFF1DC),   // vermilion
        (0x1C665B, 0xE9F5D8),   // sea green
        (0x2746B8, 0xFFE9A8),   // cobalt
        (0xF4B8C4, 0x6B0F2E),   // blush
        (0xD9C3A0, 0x2B2118),   // kraft
        (0x55275B, 0xF7C9E4),   // plum
        (0xB9E0C8, 0x0F3D2E),   // mint
        (0xA9CFEA, 0x12315A),   // sky
    ]

    static let symbols = [
        "leaf.fill", "moon.stars.fill", "tram.fill", "sailboat.fill", "bird.fill", "flame.fill",
        "key.fill", "umbrella.fill", "theatermasks.fill", "binoculars.fill", "airplane", "music.note",
        "snowflake", "fish.fill", "cup.and.saucer.fill", "crown.fill", "bolt.fill", "mountain.2.fill",
        "globe.europe.africa.fill", "hare.fill", "tortoise.fill", "ladybug.fill", "camera.macro",
        "sun.max.fill", "paperplane.fill", "bicycle", "ferry.fill", "lightbulb.fill", "eyeglasses", "tent.fill",
    ]
}

/// The outline of a cut, notches and punch holes included. Measured in 170ths of its width.
struct TicketShape: Shape {
    let cut: TicketLook.Cut

    func path(in r: CGRect) -> Path {
        let u = r.width / 170
        switch cut {
        case .stub:
            let x = r.minX + 126 * u
            return card(r, 7 * u).subtracting(holes(7 * u, [CGPoint(x: x, y: r.minY), CGPoint(x: x, y: r.maxY)]))
        case .raffle:
            let ys = marks(from: r.minY, to: r.maxY, every: 11 * u)
            return Path(r).subtracting(holes(3.6 * u, ys.flatMap { [CGPoint(x: r.minX, y: $0), CGPoint(x: r.maxX, y: $0)] }))
        case .stamp:
            let xs = marks(from: r.minX, to: r.maxX, every: 9 * u), ys = marks(from: r.minY, to: r.maxY, every: 9 * u)
            return Path(r).subtracting(holes(2.7 * u,
                xs.flatMap { [CGPoint(x: $0, y: r.minY), CGPoint(x: $0, y: r.maxY)] }
                + ys.flatMap { [CGPoint(x: r.minX, y: $0), CGPoint(x: r.maxX, y: $0)] }))
        case .cinema:
            return card(r, 5 * u).subtracting(Path { p in
                for x in marks(from: r.minX, to: r.maxX, every: 12 * u) {
                    for y in [r.minY + 7.5 * u, r.maxY - 7.5 * u] {
                        p.addRoundedRect(in: CGRect(x: x - 3 * u, y: y - 2.5 * u, width: 6 * u, height: 5 * u),
                                         cornerSize: CGSize(width: 1.4 * u, height: 1.4 * u))
                    }
                }
            })
        case .coupon:
            return Path(r).subtracting(holes(12 * u, [CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.minY),
                                                      CGPoint(x: r.minX, y: r.maxY), CGPoint(x: r.maxX, y: r.maxY)]))
        case .tag:
            let c = 24 * u, k = 6 * u
            return Path { p in
                p.move(to: CGPoint(x: r.minX + c, y: r.minY))
                p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.minY), tangent2End: CGPoint(x: r.maxX, y: r.maxY), radius: k)
                p.addArc(tangent1End: CGPoint(x: r.maxX, y: r.maxY), tangent2End: CGPoint(x: r.minX, y: r.maxY), radius: k)
                p.addLine(to: CGPoint(x: r.minX + c, y: r.maxY))
                p.addLine(to: CGPoint(x: r.minX, y: r.maxY - c))
                p.addLine(to: CGPoint(x: r.minX, y: r.minY + c))
                p.closeSubpath()
            }
            .subtracting(holes(5.5 * u, [CGPoint(x: r.minX + 17 * u, y: r.midY)]))
        }
    }

    private func card(_ r: CGRect, _ radius: CGFloat) -> Path { Path(roundedRect: r, cornerRadius: radius) }

    private func holes(_ radius: CGFloat, _ centres: [CGPoint]) -> Path {
        Path { p in
            for c in centres { p.addEllipse(in: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)) }
        }
    }

    /// Evenly spaced along an edge, as near `every` as divides it exactly, clear of the corners.
    private func marks(from a: CGFloat, to b: CGFloat, every pitch: CGFloat) -> [CGFloat] {
        let count = max(Int(((b - a) / pitch).rounded()), 1)
        return (0..<count).map { a + (CGFloat($0) + 0.5) * (b - a) / CGFloat(count) }
    }
}

struct TicketView: View {
    let term: String
    let date: Date

    /// Width over height, the same for every cut, so the grid keeps its rows.
    static let aspect: CGFloat = 1.55
    @Environment(\.doodle) private var doodle

    var body: some View {
        let look = TicketLook(term)
        // Everything scales off the width, so the big ticket that's handed to you lands
        // on its small slot in the grid without a line of it moving.
        GeometryReader { geo in
            let u = geo.size.width / 170
            print(look, u)
                .frame(width: geo.size.width, height: geo.size.height)
                .foregroundStyle(look.ink)
                // A little light across the card, so it reads as paper rather than a swatch.
                .overlay {
                    LinearGradient(colors: [.white.opacity(0.13), .clear, .black.opacity(0.07)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                        .allowsHitTesting(false)
                }
                .clipShape(TicketShape(cut: look.cut))
                // The paper alone casts the shadow; on the whole ticket every letter would.
                .background {
                    TicketShape(cut: look.cut).fill(look.paper)
                        .shadow(color: .black.opacity(0.22), radius: 2.5 * u, y: 1.5 * u)
                }
        }
        .aspectRatio(Self.aspect, contentMode: .fit)
        .contentShape(TicketShape(cut: look.cut))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(date >= LearnedWord.epoch
            ? "\(term), collected \(date.formatted(date: .long, time: .omitted))" : term)
    }

    /// What's printed on each cut. Two texts each, the word and the date.
    @ViewBuilder private func print(_ look: TicketLook, _ u: CGFloat) -> some View {
        switch look.cut {
        case .stub:
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    icon(look, 20 * u)
                    Spacer(minLength: 0)
                    word(doodle.face(25 * u), room: 11)
                }
                .padding(12 * u)
                .frame(width: 126 * u, alignment: .leading)
                .frame(maxHeight: .infinity)
                .overlay(alignment: .trailing) {
                    Path { p in p.move(to: CGPoint(x: u, y: 11 * u)); p.addLine(to: CGPoint(x: u, y: 99 * u)) }
                        .stroke(style: StrokeStyle(lineWidth: 1.2 * u, dash: [3 * u, 3 * u]))
                        .frame(width: 2 * u)
                        .offset(x: u)
                }
                day(.system(size: 11 * u, weight: .semibold, design: .monospaced))
                    .fixedSize()
                    .rotationEffect(.degrees(-90))
                    .frame(width: 44 * u)
            }

        case .raffle:
            VStack(spacing: 4 * u) {
                icon(look, 19 * u)
                word(doodle.face(24 * u), room: 15)
                    .multilineTextAlignment(.center)
                day(.system(size: 10 * u, weight: .semibold)).tracking(0.8 * u)
            }
            .padding(.horizontal, 20 * u)
            .padding(.vertical, 16 * u)   // inside the frame, two lines or one
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                RoundedRectangle(cornerRadius: 3 * u).strokeBorder(lineWidth: 1.4 * u).padding(8 * u)
                RoundedRectangle(cornerRadius: 1.5 * u).strokeBorder(lineWidth: 0.6 * u).padding(11.5 * u)
            }

        case .stamp:
            // Printed the other way round: a block of ink with the paper showing through.
            ZStack {
                look.ink
                icon(look, 82 * u)
                    .opacity(0.2)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .offset(x: 14 * u, y: 16 * u)
                VStack(alignment: .leading, spacing: 0) {
                    day(.system(size: 10 * u, weight: .semibold))
                    Spacer(minLength: 0)
                    word(doodle.face(26 * u).italic(), room: 15)
                }
                .padding(10 * u)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            .foregroundStyle(look.paper)
            .clipped()
            .padding(9 * u)

        case .cinema:
            VStack(alignment: .leading, spacing: 1 * u) {
                word(.system(size: 31 * u, weight: .heavy).width(.compressed), room: 17)
                    .textCase(.uppercase)
                    // Two lines reach up beside the icon.
                    .padding(.trailing, TicketLook.set(term, room: 17).count > 1 ? 30 * u : 0)
                day(.system(size: 11 * u, weight: .medium).width(.condensed))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .overlay(alignment: .topTrailing) { icon(look, 24 * u) }
            .padding(.horizontal, 12 * u)
            .padding(.vertical, 20 * u)
            .background { Rays().fill(look.ink.opacity(0.1)) }

        case .coupon:
            HStack(spacing: 11 * u) {
                icon(look, 27 * u)
                VStack(alignment: .leading, spacing: 4 * u) {
                    word(.system(size: 22 * u, weight: .bold, design: .rounded), room: 12)
                    day(.system(size: 10.5 * u, weight: .semibold, design: .rounded))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.leading, 19 * u)
            .padding(.trailing, 14 * u)
            .padding(.vertical, 14 * u)
            .frame(maxHeight: .infinity)
            .overlay { TicketShape(cut: .coupon).stroke(lineWidth: 1.1 * u).padding(5.5 * u) }

        case .tag:
            VStack(alignment: .leading, spacing: 6 * u) {
                word(.system(size: 20 * u, weight: .semibold, design: .monospaced), room: 13)
                Rectangle().frame(height: 0.8 * u)
                HStack {
                    day(.system(size: 10.5 * u, weight: .medium, design: .monospaced))
                    Spacer(minLength: 4 * u)
                    icon(look, 17 * u)
                }
            }
            .padding(.leading, 34 * u)
            .padding(.trailing, 13 * u)
            .frame(maxHeight: .infinity)
            .overlay(alignment: .leading) {
                Circle().stroke(lineWidth: 2.4 * u).frame(width: 15 * u).offset(x: 9.5 * u)
            }
        }
    }

    private func word(_ font: Font, room: Int) -> some View {
        let lines = TicketLook.set(term, room: room)
        return Text(lines.joined(separator: "\n"))
            .font(font)
            // Exactly the lines it was set in, so a line too wide shrinks to fit rather
            // than breaking again wherever it happens to run out.
            .lineLimit(lines.count)
            .minimumScaleFactor(0.3)
    }

    /// Words read before the log kept times have no day to print.
    private func day(_ font: Font) -> some View {
        Text(date >= LearnedWord.epoch ? date.formatted(.dateTime.day().month(.abbreviated).year()) : "Earlier")
            .font(font)
            .lineLimit(1)
    }

    /// Boxed by height and width both, so a wide bicycle weighs what a tall key does.
    /// Ink seen through the symbol, not the symbol tinted: some of them (lightbulb, sun,
    /// tortoise) ignored a dark tint and came out white.
    private func icon(_ look: TicketLook, _ size: CGFloat) -> some View {
        Rectangle()
            .frame(width: size, height: size)
            .mask { Image(systemName: look.symbol).resizable().scaledToFit() }
    }
}

/// A sunburst out of the top right corner, behind the cinema ticket's icon.
private struct Rays: Shape {
    func path(in r: CGRect) -> Path {
        Path { p in
            let centre = CGPoint(x: r.maxX * 0.86, y: r.height * 0.3), reach = r.width * 1.2
            for i in 0..<14 {
                let a = Double(i) / 14 * 2 * .pi
                p.move(to: centre)
                for edge in [a, a + .pi / 14] {
                    p.addLine(to: CGPoint(x: centre.x + reach * cos(edge), y: centre.y + reach * sin(edge)))
                }
                p.closeSubpath()
            }
        }
    }
}

#Preview {
    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
        ForEach(["ephemeral", "petrichor", "bite the bullet", "sonder", "trade", "validate", "global",
                 "lightheaded", "halcyon", "bite off more than you can chew", "antidisestablishmentarianism"], id: \.self) { TicketView(term: $0, date: .now) }
    }
    .padding()
    .frame(width: 390)
}
