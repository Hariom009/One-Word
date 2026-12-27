//
//  Reminder.swift
//  OneWord
//
//  One notification a day, with the day's word in it. Local only: nothing leaves the
//  device. Each day's is written ahead, since the app isn't running when it lands.
//
//  Never a second one, and never about what you missed. Asked for after your first finished
//  round (RoundView), or from Settings — not at launch.
//

import Foundation
import UserNotifications

enum Reminder {
    static let enabledKey = "reminderOn"
    /// Minutes after midnight.
    static let minuteKey = "reminderMinute"
    static let defaultMinute = 9 * 60

    // ponytail: two weeks ahead, topped up every time the app is opened or left. Someone away
    // longer stops hearing from us, which is the right end for a reminder nobody answers.
    static let days = 14

    struct Day: Equatable {
        let date: Date
        let word: Word
    }

    /// The days to come and each one's word, exactly as Home and the widget pick it: the
    /// refresh offset carries on, a fresh catch's pin is today's only. Pure, so
    /// tools/check_rounds.sh can hold it to that.
    static func plan(from now: Date, minute: Int, words: WordProvider, offset: Int, pinned: Word?,
                     calendar: Calendar = .current) -> [Day] {
        let today = calendar.startOfDay(for: now)
        return (0..<days).compactMap { ahead in
            guard let day = calendar.date(byAdding: .day, value: ahead, to: today),
                  // By the clock, not by adding minutes: a clock change would move it an hour.
                  let at = calendar.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
                  at > now
            else { return nil }
            return Day(date: at, word: words.word(for: day, offset: offset, pinned: ahead == 0 ? pinned : nil))
        }
    }

    /// Asks the system, once; after that it answers from what you chose. False when refused.
    static func allow() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Rewrites everything pending from the settings as they stand. Off clears the lot.
    static func reschedule(now: Date = .now) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: (0..<days).map(id))
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: enabledKey) else { return }
        let minute = defaults.object(forKey: minuteKey) as? Int ?? defaultMinute
        let coming = plan(from: now, minute: minute, words: WordProvider(resource: Wordbook.selected.id),
                          offset: WordSelectionStore.offset, pinned: SavedWords.pinned)
        for (index, day) in coming.enumerated() where day.word.term != SavedWords.placeholder.term {
            let content = UNMutableNotificationContent()
            content.title = day.word.term
            content.body = day.word.definition
            content.sound = .default
            let at = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: day.date)
            center.add(UNNotificationRequest(identifier: id(index), content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: at, repeats: false)))
        }
    }

    nonisolated private static func id(_ index: Int) -> String { "word-\(index)" }
}
