//  Metrics.swift
//  Chassis — spacing, radii, hit targets, motion.
//
//  Authority: scratchpad/swift/design.md §4. These are the complete sets: if a value is not
//  here, it is not in the design. Do not invent a 6, a 20, or a radius of 12.

import SwiftUI

// MARK: - Spacing

/// The spacing scale. 2, 4, 8, 12, 16, 24, 32, 48 — nothing between.
enum Space {
    static let xxs: CGFloat = 2
    static let xs:  CGFloat = 4
    static let s:   CGFloat = 8
    static let m:   CGFloat = 12
    static let l:   CGFloat = 16
    static let xl:  CGFloat = 24
    static let xxl: CGFloat = 32
    static let xxxl: CGFloat = 48
}

// MARK: - Radii

/// The radius scale. Every rounded rectangle in the app uses `.continuous`.
enum Radius {
    /// Bars, ticks, the logged-set leading marker.
    static let bar:   CGFloat = 4
    /// Wells and chips.
    static let well:  CGFloat = 10
    /// Cards.
    static let card:  CGFloat = 14
    /// Forge loot cards.
    static let loot:  CGFloat = 18
    /// Sheets, via `.presentationCornerRadius`.
    static let sheet: CGFloat = 28
}

// MARK: - Layout

/// Layout constants shared across features. Sizes are from the one-screen visual spec
/// (design.md §6), measured for a 440pt-wide device: 16pt margins → 408pt of content.
enum Metrics {
    /// Minimum tappable edge. A **floor**, not a target — 44 is the smallest legal size,
    /// not the size to aim for.
    static let hitTarget: CGFloat = 44

    /// Screen horizontal margin.
    static let gutter: CGFloat = Space.l
    /// Vertical gap between cards.
    static let gap: CGFloat = Space.m
    /// Default card radius (architecture contract name).
    static let radius: CGFloat = Radius.card

    /// Card internal padding.
    static let cardPadding: CGFloat = Space.l

    /// Hairline. 1pt, not a device pixel — these dividers are meant to be seen.
    static let hairline: CGFloat = 1
    /// Border width of an interactive element.
    static let strokeWidth: CGFloat = 1
    /// Border width of a selected/focused element.
    static let strokeWidthFocused: CGFloat = 2

    // Set row (design.md §6)

    /// Set-row height, collapsed.
    static let setRowHeight: CGFloat = 56
    /// Weight entry well.
    static let weightWellWidth: CGFloat = 92
    /// Reps entry well.
    static let repsWellWidth: CGFloat = 64
    /// Height of both wells and of the feel strip.
    static let wellHeight: CGFloat = 44
    /// Set-index column.
    static let indexWidth: CGFloat = 20
    /// The leading bar on a logged row.
    static let loggedBarWidth: CGFloat = 3
    static let loggedBarHeight: CGFloat = 32

    /// Full-width primary button (the seal).
    static let primaryButtonHeight: CGFloat = 56
    /// Floating rest-timer capsule.
    static let timerChipHeight: CGFloat = 60
    /// Height of the hero readout row.
    static let heroRowHeight: CGFloat = 68

    /// Dynamic Type size at which horizontal set-row layout stacks into two lines.
    static let stackThreshold: DynamicTypeSize = .accessibility1
}

// MARK: - Motion

/// Three curves, and no fourth. Every one of these degrades correctly under Reduce Motion
/// because the callers gate the Forge reveal on `\.accessibilityReduceMotion`.
enum Motion {
    /// State changes — a set logging, a segment selecting.
    static let state = Animation.snappy(duration: 0.22)
    /// Layout changes — a row expanding, a card appearing.
    static let layout = Animation.smooth(duration: 0.35)
    /// The Forge reveal, and nothing else.
    static let reveal = Animation.spring(response: 0.55, dampingFraction: 0.72)

    /// The reveal, honouring Reduce Motion: the spring degrades to a cross-fade.
    static func revealAnimation(reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeInOut(duration: 0.25) : Motion.reveal
    }
}

// MARK: - Shadows

/// Depth comes from surface value plus a hairline. Shadows exist in exactly two places.
enum Shadow {
    /// #1 — the floating rest-timer chip.
    static let timerColor  = Color.black.opacity(0.55)
    static let timerRadius: CGFloat = 18
    static let timerY: CGFloat = 8

    /// #2 — the Forge loot card at rank ≥ 3. Radius and opacity come from
    /// `CH.rarityGlowRadius` / `CH.rarityGlowOpacity`.
    static func loot(_ r: Rarity) -> (color: Color, radius: CGFloat) {
        (CH.rarity(r).opacity(CH.rarityGlowOpacity(r)), CH.rarityGlowRadius(r))
    }
}
