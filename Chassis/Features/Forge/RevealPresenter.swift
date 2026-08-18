//  RevealPresenter.swift — Chassis · Features/Forge
//  The hook the seal screen attaches, so the reward layer never has to reach into the loop.
//
//  Reveals are queued by the store on every commit, but the queue is only *pumped* in two
//  places: on entering the Forge, and after a session is sealed. This modifier is the second
//  of those. Applying it to a view that can be on screen mid-session would break the rule
//  that nothing takes over the screen while a weight field can be focused — so it is opt-in,
//  and the opt-in belongs to whoever owns the seal.
//
//  Usage, from the seal screen and nowhere else:
//
//      .revealQueue(isActive: hasSealed)

import SwiftUI

struct RevealQueuePresenter: ViewModifier {
    /// The gate. While false, queued reveals simply wait — they are never lost, and they
    /// are never shown over a live set row.
    let isActive: Bool

    @Environment(AppStore.self) private var store

    func body(content: Content) -> some View {
        content
            .onAppear { if isActive { ForgeHaptics.arm() } }
            .fullScreenCover(item: head) { event in
                RevealView(content: card(for: event), ranks: store.ranks) {
                    store.consumeReveal(event)
                }
            }
    }

    /// Only ever the head of the queue: one card at a time, and consuming it lets the next
    /// one through. Presenting them as a set would stack six modals, which is a punishment.
    private var head: Binding<RevealEvent?> {
        Binding(get: { isActive ? store.pendingReveals.first : nil },
                set: { new in
                    if new == nil, let event = store.pendingReveals.first {
                        store.consumeReveal(event)
                    }
                })
    }

    private func card(for event: RevealEvent) -> RevealCardContent {
        switch event {
        case let .piece(slot, _):
            return RevealCardContent(piece: store.standing(slot), isInspect: false)
        case let .set(rarity):
            return RevealCardContent(set: rarity, stats: store.derived.stats, isInspect: false)
        }
    }
}

extension View {
    /// Present queued armour reveals over this view while `isActive`. Attach on the seal
    /// screen only — never on a screen where a set can still be logged.
    func revealQueue(isActive: Bool = true) -> some View {
        modifier(RevealQueuePresenter(isActive: isActive))
    }
}
