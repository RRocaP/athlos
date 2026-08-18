//  Feedback.swift — Chassis · Features/Workout
//  Haptics for the logging loop.
//
//  UIKit on purpose, and only here: `.sensoryFeedback` on iOS 17 cannot `prepare()` a
//  generator ahead of the tap, and an unprepared generator drops the *first* hit — which in
//  this app is the first set of the session, the one that matters. Named `Feedback` rather
//  than `Haptics` so it cannot collide with the Forge's own generator wrapper.

import SwiftUI
import UIKit

@MainActor
enum Feedback {

    private static let light  = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let rigid  = UIImpactFeedbackGenerator(style: .rigid)
    private static let notice = UINotificationFeedbackGenerator()
    private static let select = UISelectionFeedbackGenerator()

    /// Called when the workout screen appears and when a tuner opens, so the next hit is crisp.
    static func warm() {
        light.prepare(); medium.prepare(); rigid.prepare(); notice.prepare(); select.prepare()
    }

    /// One 2.5 kg notch on a stepper.
    static func notch() { select.selectionChanged(); select.prepare() }

    /// The stepper hit a hard edge — the empty bar, or one rep.
    static func edge() { rigid.impactOccurred(intensity: 0.55); rigid.prepare() }

    /// A set was logged. The heaviest thing the app does.
    static func logged() { rigid.impactOccurred(intensity: 1.0); notice.prepare() }

    /// A feel was chosen.
    static func feel() { light.impactOccurred(intensity: 0.7); light.prepare() }

    /// A logged set was cleared. Undo is instant and never asks.
    static func undone() { rigid.impactOccurred(intensity: 0.8); rigid.prepare() }

    /// Rest is over.
    static func restDone() { notice.notificationOccurred(.warning); notice.prepare() }

    /// The session was sealed.
    static func sealed() { notice.notificationOccurred(.success); notice.prepare() }
}

/// Press feedback that reads as a physical control rather than a web link.
/// Prefixed so it cannot collide with a component of the same intent in `Design/Components`.
struct LoopPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}
