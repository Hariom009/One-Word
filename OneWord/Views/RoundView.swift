//
//  RoundView.swift
//  OneWord
//
//  The Daily Round pane: one question at a time, what the word means after each answer,
//  then the score, something to send a friend, and the next round tomorrow. No timer, no
//  lives and no streak. Dumb view: the round itself lives in RoundViewModel.
//

import SwiftUI
import StoreKit   // requestReview
import Combine    // NotificationCenter.publisher — MEMBER_IMPORT_VISIBILITY needs it named

struct RoundView: View {
    @State private var model = RoundViewModel()
    /// The round the review was last asked at, so reopening a result can't ask again.
    @AppStorage("reviewAskedAt") private var reviewAskedAt = 0
    @AppStorage(Reminder.enabledKey) private var reminderOn = false
    /// Answered either way, the offer under the score never comes back; Settings has the switch.
    @AppStorage("reminderOffered") private var reminderOffered = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.colorScheme) private var scheme
    @Environment(\.doodle) private var doodle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        let t = Theme.of(scheme, doodle)
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if let question = model.question {
                    dots(t, size: 10)
                    ask(question, t)
                } else {
                    result(t)
                }
            }
            .frame(maxWidth: 520, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, isPhone ? 20 : 24)
            .padding(.vertical, 24)
        }
        .paneBackground(t)
        .paneHeader("Daily Round")
        .environment(\.paneGlow, false)
        .sensoryFeedback(trigger: model.picked) { _, picked in
            picked == nil ? nil : model.isRight ? .success : .error
        }
        .onChange(of: scenePhase) { if scenePhase == .active { model.refresh() } }
        .onReceive(NotificationCenter.default.publisher(for: RoundLog.didChange)) { _ in
            model.refresh()
        }
    }

    // MARK: - The question

    @ViewBuilder private func ask(_ question: Question, _ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(kicker(question.kind))
                .font(.system(size: 11, weight: .bold))
                .textCase(.uppercase).tracking(2)
                .foregroundStyle(t.muted)
            Text(question.prompt)
                .font(doodle.face(isPhone ? 24 : 28))
                .tracking(doodle.tracking(isPhone ? 24 : 28))
                .foregroundStyle(t.ink)
                .fixedSize(horizontal: false, vertical: true)
                // Read out, a row of underscores is noise.
                .accessibilityLabel(question.prompt.replacingOccurrences(of: Question.blank, with: "blank"))
        }

        VStack(spacing: 8) {
            ForEach(Array(question.choices.enumerated()), id: \.element) { index, choice in
                option(choice, index, question, t)
            }
        }

        if model.picked != nil {
            VStack(alignment: .leading, spacing: 10) {
                Text(model.isRight ? "Right" : "It\u{2019}s \(question.term)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(t.ink)
                Text(question.meaning)
                    .font(.system(size: 14))
                    .foregroundStyle(t.definition)
                if !question.example.isEmpty {
                    Text("\u{201C}\(question.example)\u{201D}")
                        .font(doodle.face(17).italic())
                        .foregroundStyle(t.muted)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .combine)
            .transition(.opacity)

            wide("Next", t) { withAnimation(ease) { model.next() } }
                .keyboardShortcut(.defaultAction)
        }
    }

    private func kicker(_ kind: Question.Kind) -> String {
        switch kind {
        case .gap: "Fill the gap"
        case .better: "Say it in one word"
        case .comeback: "One you\u{2019}ve met before"
        }
    }

    /// One answer. Once you've picked, the right one fills in and a wrong pick is crossed:
    /// a mark as well as a colour, for anyone who can't tell the colours apart.
    private func option(_ choice: String, _ index: Int, _ question: Question, _ t: Theme) -> some View {
        let done = model.picked != nil
        let right = done && choice == question.term
        let wrong = done && choice == model.picked && !right
        return Button { withAnimation(ease) { model.choose(choice) } } label: {
            HStack(spacing: 10) {
                Text(choice).font(doodle.face(18))
                Spacer(minLength: 8)
                if right { Image(systemName: "checkmark") } else if wrong { Image(systemName: "xmark") }
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(right ? t.background : t.ink)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(right ? t.ink : t.surface, in: RoundedRectangle(cornerRadius: t.radius(10)))
            .overlay(RoundedRectangle(cornerRadius: t.radius(10)).strokeBorder(wrong ? t.ink : t.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Not `.disabled`: that greys the answer you're meant to be reading.
        .allowsHitTesting(!done)
        .opacity(done && !right && !wrong ? 0.45 : 1)
        .keyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: [])
        .accessibilityValue(right ? "Right answer" : wrong ? "Your answer, wrong" : "")
    }

    // MARK: - The result

    @ViewBuilder private func result(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Round \(model.number)")
                .font(.system(size: 11, weight: .bold))
                .textCase(.uppercase).tracking(2)
                .foregroundStyle(t.muted)
            Text("\(model.score) of \(model.marks.count)")
                .font(doodle.face(isPhone ? 52 : 64))
                .tracking(doodle.tracking(isPhone ? 52 : 64))
                .foregroundStyle(t.ink)
            dots(t, size: 16)
            Text("\(model.played == 1 ? "Your first round." : "\(model.played) rounds played.") The next one is tomorrow.")
                .font(.system(size: 14))
                .foregroundStyle(t.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        // Here and not after the last answer: the comeback word sits between the two.
        // ponytail: three fixed moments; the system decides whether to show anything at all.
        .task {
            guard model.score >= 3, model.played > reviewAskedAt, [3, 10, 30].contains(model.played) else { return }
            reviewAskedAt = model.played
            requestReview()
        }

        ShareLink(item: model.shareText) {
            wideLabel("Share your score", t)
        }
        .buttonStyle(.plain)

        if !reminderOn && !reminderOffered { offer(t) }
    }

    /// The one time the app asks to send notifications: after a round, when you know what for.
    private func offer(_ t: Theme) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Want tomorrow\u{2019}s word at 9?")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(t.ink)
                Text("One notification a day, with the word in it. Change the time in Settings.")
                    .font(.system(size: 13))
                    .foregroundStyle(t.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 20) {
                Button {
                    Task {
                        reminderOn = await Reminder.allow()
                        reminderOffered = true
                        Reminder.reschedule()
                    }
                } label: {
                    Text("Remind me").fingerSized()
                }
                .foregroundStyle(t.ink)
                Button { reminderOffered = true } label: { Text("No thanks").fingerSized() }
                    .foregroundStyle(t.muted)
            }
            .buttonStyle(.plain)
            .padding(.vertical, isTouch ? -14 : 0)
            .font(.system(size: 13, weight: .semibold))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(t.surface, in: RoundedRectangle(cornerRadius: t.radius(10)))
        .overlay(RoundedRectangle(cornerRadius: t.radius(10)).strokeBorder(t.hairline))
    }

    // MARK: - Pieces

    /// The shared questions: filled for right, a ring for wrong, faint for still to come.
    private func dots(_ t: Theme, size: CGFloat) -> some View {
        HStack(spacing: size * 0.7) {
            ForEach(0..<Rounds.size, id: \.self) { i in
                if i < model.marks.count {
                    if model.marks[i] {
                        Circle().fill(t.ink)
                    } else {
                        Circle().strokeBorder(t.ink, lineWidth: 1.5)
                    }
                } else {
                    Circle().fill(t.ink.opacity(0.14))
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityElement()
        .accessibilityLabel("\(model.score) right, \(model.marks.count) of \(Rounds.size) answered")
    }

    private func wide(_ title: String, _ t: Theme, action: @escaping () -> Void) -> some View {
        Button(action: action) { wideLabel(title, t) }.buttonStyle(.plain)
    }

    private func wideLabel(_ title: String, _ t: Theme) -> some View {
        Text(title)
            .font(.system(size: 14, weight: .medium))
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(t.background)
            .background(t.ink, in: RoundedRectangle(cornerRadius: t.radius(16)))
            .contentShape(Rectangle())
    }

    private var ease: Animation? { reduceMotion ? nil : .easeOut(duration: 0.2) }
}

#Preview {
    RoundView().frame(width: 700, height: 680)
}
