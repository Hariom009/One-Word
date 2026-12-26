#!/bin/sh
# The check for the Daily Round: rounds.json is sound and nobody has reordered it, the round
# number follows the reader's calendar day, a word moves missed → known → yours only when it
# should, the comeback question is a fair one, a round survives being left halfway, and the
# daily reminder carries the same word Home and the widget show.
#
# Compiles the REAL sources. Only AppGroup is shimmed, onto a throwaway suite of its own, so
# this can run beside the other checks and never touches the app's storage.
#
#   sh tools/check_rounds.sh
set -e

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT=/tmp/onewordrounds
rm -rf "$OUT" && mkdir -p "$OUT"
# A bare binary's bundle is the folder it sits in.
cp "$ROOT"/OneWord/Models/rounds.json "$ROOT"/OneWord/Shared/*.json "$OUT/"

cat > "$OUT/Shim.swift" <<'SWIFT'
import Foundation

nonisolated enum AppGroup {
    static let id = "com.hariom.swift.oneword.check.rounds"
    static let defaults = UserDefaults(suiteName: id)!
    static let dictionaryKey = "dictionaryID"
    static var dictionaryID: String { defaults.string(forKey: dictionaryKey) ?? "words" }
}
SWIFT

cat > "$OUT/RoundsCheck.swift" <<'SWIFT'
import Foundation

func check(_ condition: Bool, _ what: String) {
    guard condition else { fatalError("FAILED: \(what)") }
    print("  ok  \(what)")
}

@main
enum Check {
    static let calendar = Calendar.current
    static func day(_ n: Int, hour: Int = 12) -> Date {
        let base = calendar.date(from: DateComponents(year: 2027, month: 1, day: 10, hour: hour))!
        return calendar.date(byAdding: .day, value: n, to: base)!
    }
    static func wipe() { AppGroup.defaults.removePersistentDomain(forName: AppGroup.id) }

    static func main() {
        wipe()
        file(); numbers(); states(); comeback(); playing(); reminder(); level()
        wipe()
        print("\nall checks passed")
    }

    static func file() {
        print("rounds.json")
        let all = Rounds.all
        check(all.count >= 30, "at least 30 rounds")
        // Append only: a round someone has shared must stay that round.
        check(all[0].map(\.term) == ["tacit", "end of an era", "zenith", "decrepit"], "Round 1 is still Round 1")
        check(all[29].map(\.term) == ["insipid", "no hard feelings", "raucous", "obtuse"], "Round 30 is still Round 30")

        var books: [String: Set<String>] = [:]
        for (n, round) in all.enumerated() {
            guard round.count == Rounds.size else { fatalError("FAILED: round \(n + 1) has \(round.count) questions") }
            let shown = round.flatMap(\.choices)
            guard Set(shown).count == shown.count else { fatalError("FAILED: round \(n + 1) shows a word twice") }
            for q in round {
                let at = "round \(n + 1), \(q.term)"
                guard q.choices.count == 4, q.choices.contains(q.term) else { fatalError("FAILED: \(at): choices") }
                guard q.kind != .comeback, !q.meaning.isEmpty, !q.example.isEmpty else { fatalError("FAILED: \(at): content") }
                guard Shelves.isVisible(q.shelf) else { fatalError("FAILED: \(at): \(q.shelf) is hidden") }
                if books[q.shelf] == nil { books[q.shelf] = Set(WordProvider(resource: q.shelf).allWords.map(\.term)) }
                guard books[q.shelf]!.contains(q.term) else { fatalError("FAILED: \(at): not in \(q.shelf).json") }
                guard !q.prompt.localizedCaseInsensitiveContains(q.term) else { fatalError("FAILED: \(at): prompt gives it away") }
                if q.kind == .gap {
                    guard q.prompt.components(separatedBy: Question.blank).count == 2,
                          q.prompt.replacingOccurrences(of: Question.blank, with: q.term).lowercased() == q.example.lowercased()
                    else { fatalError("FAILED: \(at): the gap doesn't fill back into its sentence") }
                }
            }
        }
        check(true, "every question: four choices, the answer among them, a word its book has, no giveaway")
        let answers = all.flatMap { $0.map(\.term) }
        check(Set(answers).count == answers.count, "no word is the answer twice")
        let places = Dictionary(grouping: all.flatMap { $0 }) { $0.choices.firstIndex(of: $0.term)! }.mapValues(\.count)
        check((0..<4).allSatisfy { places[$0, default: 0] * 5 >= answers.count }, "the answer isn't always in the same place")
    }

    static func numbers() {
        print("\nround numbers")
        func on(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ zone: String) -> Int {
            var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: zone)!
            return Rounds.number(on: c.date(from: DateComponents(year: y, month: m, day: d, hour: h))!, calendar: c)
        }
        check(on(2026, 12, 27, 0, "Asia/Kolkata") == 1 && on(2026, 12, 27, 23, "Asia/Kolkata") == 1, "all of the first day is Round 1")
        check(on(2026, 12, 28, 0, "Asia/Kolkata") == 2, "midnight brings the next")
        check(on(2020, 1, 1, 12, "Asia/Kolkata") == 1, "a clock set to the past still gets a round")
        check(on(2027, 7, 1, 1, "America/New_York") == on(2027, 7, 1, 23, "Pacific/Auckland"), "same date, same round, anywhere and across clock changes")
        var buddhist = Calendar(identifier: .buddhist); buddhist.timeZone = TimeZone(identifier: "Asia/Bangkok")!
        check(Rounds.number(on: day(0), calendar: buddhist) < 100, "a Buddhist calendar isn't 543 years ahead")
        check(Rounds.questions(for: Rounds.all.count + 1) == Rounds.all[0], "past the last round it starts over")
    }

    static func states() {
        print("\nmissed, known, yours")
        let known = Recall.after(nil, correct: true, at: day(0))
        check(known.state == .known, "right the first time is Known")
        check(Recall.after(known, correct: true, at: day(1)) == known, "right again next day changes nothing, the clock included")
        check(Recall.after(known, correct: true, at: day(3)).state == .yours, "right again three days on is Yours")
        let missed = Recall.after(Recall(state: .yours, at: day(0)), correct: false, at: day(9))
        check(missed.state == .missed, "a miss takes even a Yours back")
        check(!missed.isDue(on: day(9)) && missed.isDue(on: day(10, hour: 0)), "and is due from tomorrow, not today")
        check(!known.isDue(on: day(2)) && known.isDue(on: day(3, hour: 0)), "a Known word is due after three days")
        check(!Recall(state: .yours, at: day(0)).isDue(on: day(400)), "a Yours word is left alone")
        check(Recall.after(missed, correct: true, at: day(10)).state == .known, "a miss put right is Known again")
    }

    static func comeback() {
        print("\nthe comeback word")
        wipe()
        check(Recalls.comeback(on: day(0), besides: []) == nil, "a new reader has none")
        let book = WordProvider(resource: "classical").allWords
        LearnedWords.all = ["classical": [book[0].term: day(-1), book[1].term: day(-5), book[2].term: day(0)]]
        check(Recalls.comeback(on: day(0), besides: [])?.term == book[0].term, "with nothing due, the last word read before today")
        check(Recalls.comeback(on: day(0), besides: [book[0].term])?.term == book[1].term, "never one the round just asked")
        Recalls.record(book[7].term, in: "classical", correct: true, at: day(-6))
        check(Recalls.comeback(on: day(0), besides: [])?.term == book[7].term, "a rested Known word outranks a read one")
        Recalls.record(book[8].term, in: "classical", correct: false, at: day(-1))
        check(Recalls.comeback(on: day(0), besides: [])?.term == book[8].term, "and a missed word outranks both")
        wipe()
        Recalls.all = ["classical": ["gone from the book": Recall(state: .missed, at: day(-2))],
                       "emotions": ["hiraeth": Recall(state: .missed, at: day(-2))]]
        check(Recalls.comeback(on: day(0), besides: []) == nil, "a word gone from its book, or on a hidden shelf, is passed over")

        for shelf in ["words", "idioms", "classical"] {
            let pool = WordProvider(resource: shelf).allWords
            var asked = 0
            // ponytail: every 25th word. All 11,000 would take minutes and find the same faults.
            for word in stride(from: 0, to: pool.count, by: 25).map({ pool[$0] }) {
                guard let q = Recalls.question(for: word, in: shelf, from: pool) else { continue }
                asked += 1
                guard Set(q.choices).count == 4, q.choices.contains(word.term),
                      !q.prompt.localizedCaseInsensitiveContains(word.term) else { fatalError("FAILED: \(shelf): \(q)") }
            }
            check(asked * 25 > pool.count * 9 / 10, "\(shelf): nearly any word can be asked, with four different answers")
        }
    }

    static func playing() {
        print("\nplaying a round")
        wipe()
        LearnedWords.all = ["classical": [WordProvider(resource: "classical").allWords[0].term: day(-1)]]
        let number = Rounds.number(on: day(0)), questions = Rounds.questions(for: number)
        var model = RoundViewModel(on: day(0))
        check(model.number == number && model.question == questions[0] && model.marks.isEmpty, "opens on the day's first question")
        model.next(on: day(0))
        check(model.question == questions[0], "can't be skipped")
        model.choose(questions[0].term)
        model.choose(questions[0].choices.first { $0 != questions[0].term }!)
        check(model.marks == [true] && model.isRight, "one answer each: a second tap changes nothing")
        check(LearnedWords.all[questions[0].shelf]?[questions[0].term] != nil, "an answered word counts as met")

        model = RoundViewModel(on: day(0))
        check(model.question == questions[1] && model.marks == [true], "left halfway, it picks up at the next question")
        check(RoundLog.played == 0, "and isn't counted as played yet")
        model.choose(questions[1].choices.first { $0 != questions[1].term }!)
        check(!model.isRight && Recalls.all[questions[1].shelf]?[questions[1].term]?.state == .missed, "a wrong answer is a missed word")
        model.next(on: day(0))
        for q in questions[2...] { model.choose(q.term); model.next(on: day(0)) }
        check(RoundLog.played == 1 && model.played == 1 && model.score == 3, "four answers finish it")
        check(model.question?.kind == .comeback, "then your own word")
        model.choose(model.question!.term); model.next(on: day(0))
        check(model.question == nil && model.score == 3 && model.marks.count == 4, "which the score leaves out")
        check(model.shareText.hasPrefix("One Word \u{00B7} Round \(number)\n\u{25CF} \u{25CB} \u{25CF} \u{25CF}  3 of 4\nhttps://"), "the share text is the score as dots")
        check(!questions.contains { model.shareText.localizedCaseInsensitiveContains($0.term) }, "with no answer in it")

        check(RoundViewModel(on: day(0)).question == nil, "a finished round can't be replayed")
        model.refresh(on: day(1))
        check(model.number == number + 1 && model.question != nil, "tomorrow brings the next")
        model.refresh(on: day(0))
        check(model.number == number && model.question == nil, "crossing back into yesterday finds it finished")
    }

    static func reminder() {
        print("\nthe reminder")
        let words = WordProvider(resource: "classical")
        let pin = Word(term: "caught", partOfSpeech: "", hindi: "", definition: "d", example: "")
        let early = Reminder.plan(from: day(0, hour: 8), minute: 9 * 60 + 30, words: words, offset: 2, pinned: pin)
        check(early.count == Reminder.days && early.first?.word.term == "caught", "before its time, today is included, pin and all")
        check(early.dropFirst().enumerated().allSatisfy { $1.word.term == words.word(for: day($0 + 1), offset: 2).term },
              "every later day carries the word Home and the widget will show")
        check(early.allSatisfy { calendar.component(.hour, from: $0.date) == 9 && calendar.component(.minute, from: $0.date) == 30 }, "at the time picked")
        check(Set(early.map { calendar.startOfDay(for: $0.date) }).count == early.count, "one a day, never two")
        let late = Reminder.plan(from: day(0, hour: 10), minute: 9 * 60 + 30, words: words, offset: 0, pinned: nil)
        check(late.count == Reminder.days - 1 && late.allSatisfy { $0.date > day(0, hour: 10) }, "past its time, today is skipped")
    }

    static func level() {
        print("\nthe starting level")
        let levels = (0...Level.probes.count).map { Level.suggested(known: $0) }
        check(levels.first == .everyday && levels.last == .advanced, "knowing none starts Everyday, knowing all starts Advanced")
        check(levels == levels.sorted { Level.allCases.firstIndex(of: $0)! < Level.allCases.firstIndex(of: $1)! }, "knowing more never starts you lower")
        check(Set(Level.allCases.map(\.book.id)).count == 3, "each level opens a different book that's on show")
    }
}
SWIFT

# -default-isolation MainActor mirrors the project's SWIFT_DEFAULT_ACTOR_ISOLATION.
swiftc -O -default-isolation MainActor -o "$OUT/check" \
    "$ROOT/OneWord/Shared/Word.swift" "$ROOT/OneWord/Shared/WordProvider.swift" \
    "$ROOT/OneWord/Shared/SavedWords.swift" "$ROOT/OneWord/Shared/WordSelectionStore.swift" \
    "$ROOT/OneWord/Shared/Theme.swift" "$ROOT/OneWord/Shared/Shelves.swift" \
    "$ROOT/OneWord/Models/Wordbook.swift" "$ROOT/OneWord/Models/LearnedWords.swift" \
    "$ROOT/OneWord/Models/Rounds.swift" "$ROOT/OneWord/Models/Recall.swift" \
    "$ROOT/OneWord/Models/Reminder.swift" "$ROOT/OneWord/Models/Level.swift" \
    "$ROOT/OneWord/Models/Sharing.swift" "$ROOT/OneWord/ViewModels/RoundViewModel.swift" \
    "$OUT/Shim.swift" "$OUT/RoundsCheck.swift"

"$OUT/check"
