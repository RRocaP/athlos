//  Haptics.swift
//  Chassis — the physical half of the feedback design.
//
//  Authority: scratchpad/swift/design.md §4.
//
//  This is one of exactly two justified UIKit imports in the app. SwiftUI's `.sensoryFeedback`
//  on iOS 17 covers most of the vocabulary but not the `.rigid` impact used for the set-logged
//  tick, and gives no control over generator preparation — which matters, because the tick has
//  to land on the same frame as the checkmark or the whole logging loop feels late.
//
//  The six events below are the complete list. A feature does not invent a seventh.

import UIKit

@MainActor
enum ChassisHaptics {

    /// A set was logged. Rigid: it should feel like a plate seating, not a notification.
    static func setLogged() {
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
    }

    /// A feel segment was chosen.
    static func feelSelected() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    /// The session was sealed.
    static func sealed() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// A piece of armour ranked up. Heavy, then success 120 ms later — the two-beat pattern
    /// is what makes the reveal read as an event rather than a confirmation.
    static func rankUp() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    /// A Mythic drop. Two hammer strikes and then the success — the only three-beat pattern
    /// in the app, and the second strike is what tells the hand this is not a rank-up.
    /// 0 / 90 / 260 ms: the strikes are close enough to read as one blow with a rebound.
    static func mythicDrop() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(90))
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred(intensity: 0.7)
            try? await Task.sleep(for: .milliseconds(170))
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    /// The rest timer finished.
    static func timerComplete() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// Call before a burst of feedback (opening a set row) so the first tap is not late.
    static func prepare() {
        UIImpactFeedbackGenerator(style: .rigid).prepare()
    }
}
