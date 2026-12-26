//
//  Recall.swift
//  OneWord
//
//  What you actually know, as opposed to what you've looked at (LearnedWords). A word you
//  answer right is Known; right again three or more days later, it's Yours; answer it
//  wrong and it comes back tomorrow, whatever it was before.
//

import Foundation

struct Recall: Codable, Equatable {
    enum State: Int, Codable { case missed, known, yours }

    var state: State
    /// When the answer that set this state was given.
    var at: Date

    /// How long a right answer rests before the word is asked again. Getting it right a
    /// minute after reading the meaning says nothing.
    static let rest = 3

    /// The next state. A right answer before the rest is up leaves the word, and its
    /// clock, alone.
    static func after(_ old: Recall?, correct: Bool, at now: Date, calendar: Calendar = .current) -> Recall {
        guard correct else { return Recall(state: .missed, at: now) }
        guard let old, old.state != .missed else { return Recall(state: .known, at: now) }
        return old.isDue(on: now, calendar: calendar) || old.state == .yours
            ? Recall(state: .yours, at: now) : old
    }

    /// Ready to be asked again: a miss from tomorrow, a Known word once it has rested.
    /// A word that's Yours is left alone.
    func isDue(on now: Date, calendar: Calendar = .current) -> Bool {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: at),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        return switch state {
        case .missed: days >= 1
        case .known: days >= Self.rest
        case .yours: false
        }
    }
}

enum Recalls {
    static let didChange = Notification.Name("RecallsDidChange")
    private static let key = "recalls"

    /// dictionary id → (term → where you stand with it).
    // ponytail: a state and a date per answered word, ~50 bytes, five a day at most — about
    // 90KB after a year of never missing one, against iCloud's 1MB (see CloudSync).
    static var all: [String: [String: Recall]] {
        get {
            AppGroup.defaults.data(forKey: key)
                .flatMap { try? JSONDecoder().decode([String: [String: Recall]].self, from: $0) } ?? [:]
        }
        set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            AppGroup.defaults.set(data, forKey: key)
        }
    }

    static func record(_ term: String, in shelf: String, correct: Bool, at now: Date = .now) {
        var recalls = all
        recalls[shelf, default: [:]][term] = .after(recalls[shelf]?[term], correct: correct, at: now)
        all = recalls
        NotificationCenter.default.post(name: didChange, object: nil)
    }

    static func count(_ state: Recall.State) -> Int {
        all.values.reduce(0) { $0 + $1.values.count { $0.state == state } }
    }

    // MARK: - The word that comes back

    /// Your own fifth question, or nil when there's nothing to ask. Missed words first,
    /// then ones resting long enough, oldest first; with none due, the last word you read
    /// before today — which makes yesterday's word of the day today's question.
    static func comeback(on now: Date, besides asked: Set<String>, calendar: Calendar = .current) -> Question? {
        // Bookmarks repeats words from other shelves, and a Cats & Dogs entry is a sound.
        let shelves = Shelves.visible.subtracting(["pets", SavedWords.resource])
        let recalls = all
        let due = recalls.filter { shelves.contains($0.key) }
            .flatMap { shelf, terms in terms.map { (shelf: shelf, term: $0.key, recall: $0.value) } }
            .filter { $0.recall.isDue(on: now, calendar: calendar) }
            .sorted { ($0.recall.state.rawValue, $0.recall.at, $0.term) < ($1.recall.state.rawValue, $1.recall.at, $1.term) }
            .map { (shelf: $0.shelf, term: $0.term) }
        let today = calendar.startOfDay(for: now)
        let met = LearnedWords.all.filter { shelves.contains($0.key) }
            .flatMap { shelf, terms in terms.map { (shelf: shelf, term: $0.key, seen: $0.value) } }
            .filter { $0.seen < today && recalls[$0.shelf]?[$0.term] == nil }
            .sorted { ($0.seen, $0.term) > ($1.seen, $1.term) }
            .map { (shelf: $0.shelf, term: $0.term) }

        // A word can leave its book in an update, so keep going until one can be asked.
        for pick in (due + met.prefix(20)) where !asked.contains(pick.term) {
            let pool = WordProvider(resource: pick.shelf).allWords
            if let word = pool.first(where: { $0.term == pick.term }),
               let question = question(for: word, in: pick.shelf, from: pool) { return question }
        }
        return nil
    }

    /// The meaning, and four words to pick from.
    static func question(for word: Word, in shelf: String, from pool: [Word]) -> Question? {
        guard !word.definition.isEmpty else { return nil }
        // ponytail: two meanings that share a longish word may be near-synonyms, and two right
        // answers would ruin the question. Crude, but it needs no index; the embedding in
        // RelatedWords is the upgrade if a pair ever slips through.
        let meaning = keywords(word.definition)
        var wrong: [String] = []
        for other in pool.shuffled() where wrong.count < 3 {
            guard other.term.lowercased() != word.term.lowercased(), other.partOfSpeech == word.partOfSpeech,
                  !wrong.contains(other.term), meaning.isDisjoint(with: keywords(other.definition))
            else { continue }
            wrong.append(other.term)
        }
        guard wrong.count == 3 else { return nil }
        return Question(kind: .comeback,
                        // Some meanings name the word they define.
                        prompt: word.definition.replacingOccurrences(of: word.term, with: Question.blank,
                                                                     options: .caseInsensitive),
                        term: word.term, choices: (wrong + [word.term]).shuffled(), shelf: shelf,
                        meaning: word.definition, example: word.example)
    }

    private static func keywords(_ text: String) -> Set<String> {
        Set(text.lowercased().split { !$0.isLetter }.filter { $0.count > 4 }.map(String.init))
    }
}
