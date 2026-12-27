//
//  CollectionView.swift
//  OneWord
//
//  Every word you have, as tickets, newest first: the ones you read in the app and the
//  ones you added yourself off a photo. Plus opens the camera (a photo file on the Mac);
//  the word you pick there is printed, torn off and dropped into its place in the grid.
//

import SwiftUI
import Combine   // NotificationCenter.publisher — MEMBER_IMPORT_VISIBILITY needs it named

struct CollectionView: View {
    private enum Source: String, CaseIterable { case all = "All", app = "From the app", added = "Added by me" }

    @State private var log: [LearnedWord] = []
    // Cached, not computed: filtering the whole log on every `body` pass stutters.
    @State private var tickets: [LearnedWord] = []
    /// Different words in the log, the same count Profile shows.
    @State private var total = 0
    @State private var source = Source.all
    @State private var query = ""
    /// The ticket you tapped, its entry shown as a sheet.
    @State private var opened: LearnedWord?

    @State private var adding = false
    /// Picked in the add screen, collected once that screen is out of the way.
    @State private var chosen: String?
    /// The ticket being handed to you. Its slot in the grid stays empty until it lands.
    @State private var arriving: LearnedWord?

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.doodle) private var doodle

    var body: some View {
        let t = Theme.of(scheme, doodle)
        ScrollViewReader { proxy in
            // A ZStack, not a Group, so the header's field keeps its focus when the grid
            // and the empty state trade places mid-word.
            ZStack {
                if tickets.isEmpty { emptyState(t) } else { grid }
            }
            .onChange(of: arriving?.id) { _, id in
                if let id { proxy.scrollTo(id) }
            }
        }
        .paneBackground(t)
        .paneHeader("Words met", back: true, below: AnyView(controls)) {
            if !isPhone { search }
            Button { adding = true } label: { Label("Add a word", systemImage: "plus") }
                .help("Add a word from a photo")
                .disabled(arriving != nil)
        }
        // Outside the header, so the page behind the new ticket dims as one.
        .overlayPreferenceValue(TicketSlot.self) { slot in
            if let arriving {
                TicketArrival(ticket: arriving, slot: slot, ground: t.background, ink: t.ink) { self.arriving = nil }
                    .id(arriving.id)
            }
        }
        .sheet(item: $opened) { ticket in
            // The sheet's own stack, so a related word can still push within it.
            NavigationStack {
                WordDetail(word: LearnedWords.entry(for: ticket), shelf: ticket.shelf, close: { opened = nil })
            }
            // A phone's sheet is the screen's width: a 520pt floor centres the page and clips both edges.
            .frame(minWidth: isPhone ? nil : 520, idealWidth: isPhone ? nil : 600, minHeight: 560, idealHeight: 680)
        }
        #if os(iOS)
        .fullScreenCover(isPresented: $adding, onDismiss: collect) { addWord }
        #else
        .sheet(isPresented: $adding, onDismiss: collect) { addWord.frame(width: 520, height: 600) }
        #endif
        .onAppear(perform: reload)
        // A word read off this very page, or synced from the other device, adds to it.
        .onReceive(NotificationCenter.default.publisher(for: LearnedWords.didChange)) { _ in reload() }
        .onChange(of: query) { rebuild() }
        .onChange(of: source) { rebuild() }
        .environment(\.paneGlow, false)
    }

    private var addWord: some View {
        AddWordView(collected: Set(log.lazy.filter { $0.shelf == LearnedWords.added }.map(\.word.term))) { chosen = $0 }
    }

    // MARK: - The tickets

    private func reload() {
        log = LearnedWords.log
        total = Set(log.map(\.word.term)).count
        rebuild()
    }

    /// One ticket a word. The log keeps a sighting per dictionary, and two of those would
    /// print the same ticket twice; it's newest first, so the latest is the one that stays.
    private func rebuild() {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        var seen = Set<String>()
        tickets = log.filter {
            (source == .all || (source == .added) == ($0.shelf == LearnedWords.added))
                && (q.isEmpty || $0.word.term.localizedCaseInsensitiveContains(q))
                && seen.insert($0.word.term).inserted
        }
    }

    /// The add screen has closed. Record the word, make sure the grid is showing where it
    /// goes, and hand its ticket over.
    private func collect() {
        guard let term = chosen else { return }   // closed without picking
        chosen = nil
        query = ""
        if source == .app { source = .all }
        LearnedWords.add(term)
        reload()
        arriving = tickets.first { $0.shelf == LearnedWords.added && $0.word.term == term }
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: isPhone ? 150 : 190), spacing: 14)], spacing: 14) {
                ForEach(tickets) { ticket in
                    Button { opened = ticket } label: { TicketView(term: ticket.word.term, date: ticket.seenAt) }
                        .buttonStyle(TicketPress())
                        .opacity(ticket.id == arriving?.id ? 0 : 1)
                        .anchorPreference(key: TicketSlot.self, value: .bounds) { ticket.id == arriving?.id ? $0 : nil }
                }
            }
            .padding(.horizontal, 16)   // the header's own margin
            .padding(.top, 8)
            .padding(.bottom, 24)
            // The others step aside for a new one, and close up under a filter.
            .animation(reduceMotion ? nil : .snappy(duration: 0.35), value: tickets)
        }
    }

    // MARK: - Header

    private var search: some View {
        HeaderSearchField(prompt: "Search \(total.formatted()) words", text: $query)
    }

    private var controls: some View {
        VStack(spacing: 8) {
            if isPhone { search }
            Picker("Show", selection: $source) {
                ForEach(Source.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: isPhone ? .infinity : 320)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func emptyState(_ t: Theme) -> some View {
        let (title, note): (String, String) = if !query.isEmpty {
            ("No words match", "Nothing here matches \u{201C}\(query)\u{201D}.")
        } else {
            switch source {
            case .all: ("No tickets yet", "Read a word in full, or tap plus to add one from a photo.")
            case .app: ("Nothing read yet", "Every word you read in full in the app gets a ticket here.")
            case .added: ("Nothing added yet", "Tap plus and take a photo of a word you want to keep.")
            }
        }
        return VStack(spacing: 14) {
            BlankTicket(t: t).frame(width: 150)
            Text(title).font(doodle.face(26)).tracking(doodle.tracking(26)).foregroundStyle(t.ink)
            Text(note)
                .font(.system(size: 13))
                .foregroundStyle(t.muted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(40)
    }
}

/// Where a ticket will go: its outline, dashed.
struct BlankTicket: View {
    let t: Theme
    var body: some View {
        TicketShape(cut: .stub)
            .stroke(t.muted.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            .aspectRatio(TicketView.aspect, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

/// Gives a little under the finger.
private struct TicketPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - The new ticket

/// The empty place in the grid the arriving ticket is headed for.
private struct TicketSlot: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil
    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

/// A ticket machine: the ticket feeds out of a slot a notch at a time, is torn off, and
/// drops into its place in the grid.
private struct TicketArrival: View {
    let ticket: LearnedWord
    let slot: Anchor<CGRect>?
    let ground: Color
    let ink: Color
    let done: () -> Void

    private enum Stage { case feeding, torn, landed }
    @State private var stage = Stage.feeding
    /// Notches fed so far, out of `notches`.
    @State private var fed = 0
    @State private var open = false
    private static let notches = 5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geo in
            let width = min(geo.size.width - 72, 300)
            let height = width / TicketView.aspect
            let mouth = (geo.size.height - height) / 2
            let home = slot.map { geo[$0] }
            let landed = stage == .landed
            ZStack {
                ground.opacity(open && !landed ? 0.82 : 0)
                    .ignoresSafeArea()

                TicketView(term: ticket.word.term, date: ticket.seenAt)
                    .frame(width: width, height: height)
                    .offset(y: -height * (1 - CGFloat(fed) / CGFloat(Self.notches)))
                    // While it feeds, only what is past the mouth shows; torn off, all of it.
                    .mask {
                        Rectangle()
                            .padding(.horizontal, -40)
                            .padding(.bottom, -40)
                            .padding(.top, stage == .feeding ? 0 : -40)
                    }
                    .rotationEffect(.degrees(stage == .torn ? -5 : 0), anchor: .topTrailing)
                    .scaleEffect(landed ? (home?.width ?? width) / width : 1)
                    // No slot to go to (scrolled away, a tiny window): it fades where it is.
                    .opacity(landed && home == nil ? 0 : 1)
                    .position(x: landed ? home?.midX ?? geo.size.width / 2 : geo.size.width / 2,
                              y: landed ? home?.midY ?? geo.size.height / 2
                                        : geo.size.height / 2 + (stage == .torn ? 22 : 0))

                Capsule()
                    .fill(ink)
                    .frame(width: width + 36, height: 7)
                    .position(x: geo.size.width / 2, y: mouth)
                    .opacity(open && stage == .feeding ? 1 : 0)
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: fed)
        .sensoryFeedback(.success, trigger: stage) { $1 == .landed }
        .accessibilityHidden(true)
        .task {
            await play()
            // Cancelled is leaving the page: the slot shows its ticket next time anyway.
            done()
            AccessibilityNotification.Announcement("\(ticket.word.term) added to your collection").post()
        }
    }

    private func play() async {
        guard !reduceMotion else { return }
        do {
            withAnimation(.easeOut(duration: 0.2)) { open = true }
            try await Task.sleep(for: .milliseconds(280))
            for _ in 0..<Self.notches {
                withAnimation(.easeOut(duration: 0.11)) { fed += 1 }
                try await Task.sleep(for: .milliseconds(170))
            }
            try await Task.sleep(for: .milliseconds(120))
            withAnimation(.spring(duration: 0.35, bounce: 0.45)) { stage = .torn }
            try await Task.sleep(for: .milliseconds(620))
            withAnimation(.spring(duration: 0.55, bounce: 0.22)) { stage = .landed }
            try await Task.sleep(for: .milliseconds(600))
        } catch {}
    }
}

#Preview {
    NavigationStack { CollectionView() }
        .environment(RelatedWordsStore())
}
