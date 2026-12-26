//
//  Rounds.swift
//  OneWord
//
//  The Daily Round: four questions a day, the same four for everyone, out of rounds.json.
//  A fixed, numbered file rather than a shuffle — Swift's shuffle isn't promised to match
//  between OS versions, and two friends comparing scores have to have had the same round.
//
//  rounds.json: ONLY EVER ADD TO THE END. Reordering or removing a round changes what
//  "Round 12" means for everyone who already shared one. tools/check_rounds.sh checks it.
//

import Foundation

/// One question. Everything it shows is in the file, so editing a dictionary later can't
/// change a round someone has already played.
struct Question: Codable, Hashable {
    enum Kind: String, Codable {
        /// A sentence with the word taken out.
        case gap
        /// A plain phrase, and one sharper word for it.
        case better
        /// A word you met or missed before, asked by its meaning. Built on the device
        /// (Recalls.comeback), never in the file, and never part of the shared score.
        case comeback
    }

    let kind: Kind
    let prompt: String
    let term: String
    let choices: [String]
    /// The dictionary the word is from, so an answer counts toward the right shelf.
    let shelf: String
    let meaning: String
    let example: String

    static let blank = "______"
}

enum Rounds {
    /// Questions everyone gets, and what the shared score is out of.
    static let size = 4

    static let all: [[Question]] = {
        guard let url = Bundle.main.url(forResource: "rounds", withExtension: "json"),
              let rounds = load(url), !rounds.isEmpty
        else { fatalError("rounds.json is missing or broken — it ships with the app") }
        return rounds
    }()

    static func load(_ url: URL) -> [[Question]]? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([[Question]].self, from: $0) }
    }

    /// Which round `date` is: 27 December 2026 was Round 1, by the reader's own calendar day.
    static func number(on date: Date, calendar: Calendar = .current) -> Int {
        // Gregorian whatever the device uses: year 2026 means something else in a Buddhist calendar.
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let first = gregorian.date(from: DateComponents(year: 2026, month: 12, day: 27)) ?? date
        let days = gregorian.dateComponents([.day], from: first, to: gregorian.startOfDay(for: date)).day ?? 0
        return max(days, 0) + 1   // a clock set back before the first round still gets one
    }

    /// The file loops once it runs out: an old version keeps playing, it never goes blank.
    static func questions(for number: Int) -> [Question] { all[(number - 1) % all.count] }
}

/// What you answered, by round NUMBER, not by date: crossing a time zone back into
/// yesterday lands on a round already finished instead of offering it twice.
enum RoundLog {
    static let didChange = Notification.Name("RoundLogDidChange")
    private static let key = "rounds"

    /// Round number → right or wrong, in order. Shorter than `Rounds.size` is a round
    /// left halfway, which picks up at the next question.
    static var all: [Int: [Bool]] {
        get {
            AppGroup.defaults.data(forKey: key)
                .flatMap { try? JSONDecoder().decode([Int: [Bool]].self, from: $0) } ?? [:]
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            AppGroup.defaults.set(data, forKey: key)
        }
    }

    static func record(_ correct: Bool, round: Int) {
        var log = all
        guard log[round, default: []].count < Rounds.size else { return }
        log[round, default: []].append(correct)
        all = log
        NotificationCenter.default.post(name: didChange, object: nil)
    }

    /// Rounds finished. It only ever goes up: no streak, nothing to lose or repair.
    static var played: Int { all.values.count { $0.count >= Rounds.size } }
}
