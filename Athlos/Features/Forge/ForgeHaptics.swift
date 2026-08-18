//  ForgeHaptics.swift — Chassis · Features/Forge
//  Two pre-armed generators, and the one reason the reward layer needs its own.
//
//  `ChassisHaptics` is the app's vocabulary and every feature should use it. The reveal is
//  the single case it cannot express: its two beats are **0.73 s apart** — a rigid strike as
//  the piece starts drawing at t = 0.06, and a success notification landing on the exact
//  frame the rarity word settles at t = 0.79. `ChassisHaptics.rankUp()` pairs its two beats
//  at a fixed 120 ms, which is right for a rank-up confirmation and wrong for a sequence.
//
//  The generators are also held and re-`prepare()`d rather than constructed per call, which
//  matters here and only here: an unprepared generator drifts 40–90 ms under load, and 90 ms
//  of drift is the difference between the tap landing on the snap and landing after it.
//  Everywhere else in this layer, use `ChassisHaptics`.

import UIKit

@MainActor
enum ForgeHaptics {

    private static let notice = UINotificationFeedbackGenerator()
    private static let rigid  = UIImpactFeedbackGenerator(style: .rigid)

    /// Call before the sequence starts so the Taptic Engine is already awake.
    static func arm() {
        notice.prepare()
        rigid.prepare()
    }

    /// t = 0.06 — the piece starts being made.
    static func strike() {
        rigid.impactOccurred(intensity: 0.85)
        rigid.prepare()
    }

    /// t = 0.79 — the rarity word lands, and so does this.
    static func land() {
        notice.notificationOccurred(.success)
        notice.prepare()
    }
}
