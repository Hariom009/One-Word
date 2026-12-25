//
//  PremiumViewModel.swift
//  OneWord
//
//  The app's one StoreKit owner: whether Premium is unlocked, all three products
//  (lifetime, yearly, monthly) for their prices, and the state of a purchase in flight.
//  `celebrations` is the paywall's trigger for its confetti — bumped only by a purchase
//  that completed or a Restore that unlocked, never by launch or Transaction.updates. Every unlock or loss is mirrored
//  into the App Group through `Premium.set`, which is what the widget reads. The
//  purchase sheet itself is SwiftUI's (`\.purchase`), so PremiumBar starts it and
//  hands the result back here — this file names no views. The App Store's Apple ID is the
//  identity: any Premium entitlement it holds unlocks, on every device signed into it.
//  MainActor-isolated by default isolation.
//

import Foundation
import Observation
import StoreKit

@Observable
final class PremiumViewModel {
    enum Phase: Equatable { case idle, purchasing, pending, failed(String) }

    private(set) var isUnlocked: Bool
    /// Every product the App Store returned, by id. Empty until it answers.
    private(set) var products: [String: Product] = [:]
    /// Lifetime — what every older caller (PremiumBar, PremiumView, Profile) means by "the product".
    /// Nil until the App Store answers; the bar shows no price until then.
    var product: Product? { products[Premium.productID] }
    /// A renewing subscription is among what's owned — Profile offers Manage Subscription.
    private(set) var subscribed = false
    /// Which plan is owned, by product id — Lifetime wins over a subscription. Nil when free.
    private(set) var plan: String?
    /// A subscription's current period end, and whether it renews then or just ends.
    private(set) var periodEnd: Date?
    private(set) var willRenew = false
    /// The paywall's celebration trigger: a purchase that completed, or a Restore that
    /// unlocked. Launch and Transaction.updates only refresh, so they never bump it.
    private(set) var celebrations = 0
    private(set) var phase: Phase = .idle
    /// The product didn't load — offline, or the store isn't set up yet. The bar offers a retry.
    private(set) var storeUnavailable = false

    // ponytail: lives as long as the app (@State on OneWordApp), so the listener is never cancelled.
    @ObservationIgnored private var updates: Task<Void, Never>?
    /// Refreshes suspend while they read, so two can overlap; only the latest one applies.
    @ObservationIgnored private var generation = 0

    init() {
        // The cache first, so an owner never sees the shelf flash locked while StoreKit answers.
        // Features.premium off: never an owner, so no ring, tag or spark, and StoreKit is left alone.
        isUnlocked = Features.premium && Premium.isUnlocked
        guard Features.premium else { return }
        // Purchases from another Mac, Ask to Buy approvals, refunds, revocations — all one path.
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update { await transaction.finish() }
                await self?.refresh()
            }
        }
    }

    func allows(_ id: String) -> Bool { Premium.allows(id, unlocked: isUnlocked) }

    /// What's in the way of buying, if anything — shown in place of the pitch.
    var problem: String? {
        switch phase {
        case .failed(let message): return message
        case .pending: return "Waiting for approval."
        default: return storeUnavailable ? "The App Store isn't reachable right now." : nil
        }
    }

    /// Entitlements first — they're on this Mac and work offline — then the price, which
    /// needs the network. Neither waits on the other's failure.
    func load() async {
        guard Features.premium else { return }
        await refresh()
        let found = (try? await Product.products(for: Premium.productIDs)) ?? []
        products = Dictionary(found.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        // Still "lifetime didn't load": the free Profile's pill and note read it.
        storeUnavailable = product == nil
    }

    /// Lifetime or a live subscription: StoreKit lists a subscription here only while it's
    /// active, so an expiry drops out on its own with no dates checked.
    /// ponytail: runs at launch, after a purchase or restore, and on Transaction.updates — a
    /// lapse with no renewal sends none, so it relocks at the next launch. Also refresh on
    /// app-active if a Mac left open for weeks ever matters.
    func refresh() async {
        generation += 1
        let mine = generation
        var owned = false
        var renews = false
        var held: String?
        var end: Date?
        var autoRenews = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Premium.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                owned = true
                if held != Premium.productID { held = transaction.productID }
                if transaction.productType == .autoRenewable {
                    renews = true
                    end = transaction.expirationDate
                    if case .verified(let info)? = await transaction.subscriptionStatus?.renewalInfo {
                        autoRenews = info.willAutoRenew
                    }
                }
            }
        }
        // A newer refresh started while this one read: its snapshot is the fresher one.
        guard mine == generation else { return }
        // An Ask to Buy that was declined never sends a transaction; stop waiting on it here.
        if phase == .pending { phase = .idle }
        set(owned)
        if renews != subscribed { subscribed = renews }
        if held != plan { plan = held }
        if end != periodEnd { periodEnd = end }
        if autoRenews != willRenew { willRenew = autoRenews }
    }

    func begin() { phase = .purchasing }

    func handle(_ result: Product.PurchaseResult) async {
        switch result {
        case .success(.verified(let transaction)):
            await transaction.finish()
            // Not set(true): through refresh, so a slower refresh can't land after and relock.
            await refresh()
            phase = .idle
            // ponytail: if this refresh lost the generation race the flag may still be false here;
            // the newer refresh then shows the thank-you without confetti. Harmless.
            if isUnlocked { celebrations += 1 }
        case .success(.unverified):
            phase = .failed("Apple couldn't verify this purchase.")
        case .pending:
            phase = .pending
        case .userCancelled:
            phase = .idle
        @unknown default:
            phase = .idle
        }
    }

    func failed(_ error: Error) { phase = .failed(Self.message(for: error)) }

    func restore() async {
        let was = isUnlocked
        phase = .purchasing
        do {
            try await AppStore.sync()
            phase = .idle
        } catch StoreKitError.userCancelled {
            phase = .idle
        } catch {
            phase = .failed(Self.message(for: error))
        }
        await refresh()
        // A Restore that unlocks is celebrated like a purchase.
        if !was && isUnlocked { celebrations += 1 }
    }

    /// Always writes through — that heals a stale cache and walks a locked pick home — but
    /// only touches the observed flag when it changes, so nothing redraws for nothing.
    /// Never reached with Features.premium off: nothing loads, buys or restores.
    private func set(_ owned: Bool) {
        Premium.set(unlocked: owned)
        if owned != isUnlocked { isUnlocked = owned }
    }

    private static func message(for error: Error) -> String {
        if let store = error as? StoreKitError, case .networkError = store {
            return "The App Store isn't reachable. Try again when you're online."
        }
        if let purchase = error as? Product.PurchaseError, case .purchaseNotAllowed = purchase {
            return "Purchases aren't allowed on this device."
        }
        return "That didn't go through. Try again."
    }
}
