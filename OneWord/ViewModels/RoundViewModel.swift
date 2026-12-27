//
//  RoundViewModel.swift
//  OneWord
//
//  One day's round, question by question. Every answer is written down as it's given, so
//  quitting halfway picks up at the next question and relaunching can't replay one.
//

import Foundation
import Observation

@Observable
final class RoundViewModel {
    private(set) var number = 0
    /// The shared questions' answers so far — also the dots, and the score.
    private(set) var marks: [Bool] = []
    /// What's being asked. Nil once the round is over.
    private(set) var question: Question?
    /// The answer tapped, while its meaning is showing. Nil while the question is open.
    private(set) var picked: String?
    /// Rounds finished, ever.
    private(set) var played = 0

    private var shared: [Question] = []

    init(on date: Date = .now) { load(on: date) }

    var isRight: Bool { picked == question?.term }
    var score: Int { marks.count { $0 } }

    func choose(_ choice: String) {
        guard let question, picked == nil else { return }
        picked = choice
        let right = choice == question.term
        // Your own comeback word stays out of the score you share.
        if question.kind != .comeback {
            marks.append(right)
            RoundLog.record(right, round: number)
            played = RoundLog.played
        }
        Recalls.record(question.term, in: question.shelf, correct: right)
        // The meaning and the sentence are on screen now, which is what "met" means.
        LearnedWords.record(Word(term: question.term, partOfSpeech: "", hindi: "",
                                 definition: question.meaning, example: question.example), in: question.shelf)
    }

    func next(on date: Date = .now) {
        guard picked != nil else { return }
        let wasShared = question?.kind != .comeback
        picked = nil
        if marks.count < shared.count {
            question = shared[marks.count]
        } else {
            question = wasShared ? Recalls.comeback(on: date, besides: Set(shared.map(\.term))) : nil
        }
    }

    /// Back in the app: a new day brings its round, and a round finished on the other
    /// device shows as finished here. Never pulls a question out from under you.
    func refresh(on date: Date = .now) {
        played = RoundLog.played
        guard picked == nil, question?.kind != .comeback else { return }
        let elsewhere = RoundLog.all[number, default: []].count > marks.count
        let newDay = Rounds.number(on: date) != number && (question == nil || marks.isEmpty)
        if elsewhere || newDay { load(on: date) }
    }

    private func load(on date: Date) {
        number = Rounds.number(on: date)
        shared = Rounds.questions(for: number)
        played = RoundLog.played
        marks = RoundLog.all[number] ?? []
        question = marks.count < shared.count ? shared[marks.count] : nil
        picked = nil
    }

    /// The score as dots, with nothing that gives an answer away.
    var shareText: String {
        "One Word \u{00B7} Round \(number)\n"
            + marks.map { $0 ? "\u{25CF}" : "\u{25CB}" }.joined(separator: " ")
            + "  \(score) of \(marks.count)\n\(Sharing.link.absoluteString)"
    }
}
