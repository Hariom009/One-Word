//
//  WelcomeView.swift
//  OneWord
//
//  The front door when Features.accounts is off: the wordmark, a few words to tick off,
//  the level they suggest, and Get Started. Your name lives in Profile, where it can wait.
//  Shown once; RootView keeps the "onboarded" flag.
//

import SwiftUI
import WidgetKit

struct WelcomeView: View {
    static let onboardedKey = "onboarded"

    @AppStorage(Self.onboardedKey) private var onboarded = false
    @State private var known: Set<String> = []
    /// A level tapped by hand. It outranks the suggestion from then on.
    @State private var picked: Level?
    @State private var hindi = Level.startsWithHindi
    @Environment(\.colorScheme) private var scheme
    @Environment(\.doodle) private var doodle

    private var level: Level { picked ?? .suggested(known: known.count) }

    var body: some View {
        let t = Theme.of(scheme, doodle)
        // Scrolls only where it has to: a small phone, or a short window.
        ViewThatFits(in: .vertical) {
            content(t)
            ScrollView { content(t) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .paneBackground(t)
    }

    private func content(_ t: Theme) -> some View {
        VStack(spacing: 28) {
            VStack(spacing: 8) {
                Text("One Word")
                    .font(doodle.face(34))
                    .tracking(doodle.tracking(34))
                    .foregroundStyle(t.ink)
                Text("Which of these could you use in a sentence?")
                    .font(.system(size: 14))
                    .foregroundStyle(t.muted)
                    .multilineTextAlignment(.center)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                ForEach(Level.probes, id: \.self) { word in
                    let on = known.contains(word)
                    choice(on, t) { if on { known.remove(word) } else { known.insert(word) } } label: {
                        Text(word).font(doodle.face(16)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                }
            }

            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    ForEach(Level.allCases) { l in
                        choice(l == level, t) { picked = l } label: {
                            Text(l.title).font(.system(size: 13, weight: .medium)).lineLimit(1)
                        }
                    }
                }
                Text("Starts you on \(level.book.shortName). You can switch dictionaries any time.")
                    .font(.system(size: 12))
                    .foregroundStyle(t.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 16) {
                Toggle("Show Hindi meanings", isOn: $hindi)
                    .font(.system(size: 13))
                    .foregroundStyle(t.ink)
                    .toggleStyle(.switch)
                    .tint(t.accent)
                Button(action: start) {
                    Text("Get Started")
                        .font(.system(size: 14, weight: .medium))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(t.background)
                        .background(t.ink, in: RoundedRectangle(cornerRadius: t.radius(16)))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
            }
        }
        .frame(maxWidth: 340)
        .padding(24)
    }

    /// One tile you turn on: inked when it is, outlined when it isn't.
    private func choice<L: View>(_ on: Bool, _ t: Theme, action: @escaping () -> Void,
                                 @ViewBuilder label: () -> L) -> some View {
        Button(action: action) {
            label()
                .foregroundStyle(on ? t.background : t.ink)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(on ? t.ink : t.surface, in: RoundedRectangle(cornerRadius: t.radius(10)))
                .overlay(RoundedRectangle(cornerRadius: t.radius(10)).strokeBorder(t.hairline))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private func start() {
        AppGroup.defaults.set(level.book.id, forKey: AppGroup.dictionaryKey)
        AppGroup.defaults.set(hindi, forKey: "showHindi")
        // ponytail: off for new users only. Written here, not as the @AppStorage
        // default, so readers who onboarded earlier (key absent = shown) keep it on.
        AppGroup.defaults.set(false, forKey: "showExample")
        WidgetCenter.shared.reloadAllTimelines()
        onboarded = true
    }
}

#Preview {
    WelcomeView()
        .frame(width: 1000, height: 680)
}
