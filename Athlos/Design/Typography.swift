//  Typography.swift
//  Chassis — type tokens.
//
//  Authority: scratchpad/swift/design.md §2.
//
//  SF Pro (system), two designs, zero bundled fonts.
//    .default  — the *instrument* voice: all logging, all numbers, all data, all prose.
//    .rounded  — the *earned* voice: the progression layer only (rank and tier names, the
//                Forge, XP readouts, seals, streaks, the rest timer).
//
//  Three laws, none negotiable:
//    1. Every glyph that is a weight, rep count, set index, percentage, tonnage, streak,
//       countdown, session or week number, or e1RM is `.monospacedDigit()`. No exception:
//       five weights must form a straight right edge, and 1:59 → 1:58 must not shimmer.
//    2. Positive tracking only at 13pt and above, capped at +0.7pt. Below 13pt, tracking is 0.
//    3. Uppercase only via `.chassisLabelCapsStyle()`, only for strings ≤ 12 characters.
//
//  No serif. No monospaced letterforms anywhere — `.monospacedDigit()` gives tabular figures
//  with proportional letters, which is the actual requirement.
//
//  `Font.system(size:weight:design:)` on iOS 17 already scales with Dynamic Type against the
//  .body curve, which is why there is no `relativeTo` shim and no `UIFontMetrics`. The two
//  tokens that must not wrap — `.chassisHero` and `.chassisTimer` — carry an explicit
//  Dynamic Type ceiling at the view instead (see the style modifiers below).

import SwiftUI

extension Font {

    // MARK: Hero / display

    /// 56/bold, tabular. The working-weight readout. **One per screen, and only there.**
    static let chassisHero         = Font.system(size: 56, weight: .bold).monospacedDigit()
    /// 34/bold. Screen titles — "Session D", "Block 2 · Week 6".
    static let chassisDisplay      = Font.system(size: 34, weight: .bold)
    /// 24/semibold. Exercise names, sheet titles.
    static let chassisTitle        = Font.system(size: 24, weight: .semibold)
    /// 24/bold rounded. Tier name in the Forge, rank-up headline. Progression layer only.
    static let chassisTitleRounded = Font.system(size: 24, weight: .bold, design: .rounded)
    /// 19/semibold. Card headers, "Set 3 of 5".
    static let chassisHeadline     = Font.system(size: 19, weight: .semibold)

    // MARK: Body

    /// 17/regular. Coach copy, programme notes, all prose. Pair with `.chassisProse()`.
    static let chassisBody         = Font.system(size: 17, weight: .regular)
    /// 17/semibold. Inline emphasis inside coach copy.
    static let chassisBodyEmphasis = Font.system(size: 17, weight: .semibold)
    /// 15/regular. Cues, substitutions, secondary prose.
    static let chassisCallout      = Font.system(size: 15, weight: .regular)

    // MARK: Numbers — always tabular

    /// 22/semibold, tabular. Weight and reps inside a set row.
    static let chassisNumber      = Font.system(size: 22, weight: .semibold).monospacedDigit()
    /// 17/medium, tabular. Last-time values, plate maths, metrics.
    static let chassisNumberSmall = Font.system(size: 17, weight: .medium).monospacedDigit()
    /// 28/bold rounded, tabular. Forge stat values, streaks, tonnage.
    static let chassisStat        = Font.system(size: 28, weight: .bold, design: .rounded).monospacedDigit()
    /// 44/semibold rounded, tabular. The rest timer.
    static let chassisTimer       = Font.system(size: 44, weight: .semibold, design: .rounded).monospacedDigit()

    // MARK: Labels

    /// 13/semibold. Section labels. **Sentence case.** Pair with `.chassisLabelStyle()`.
    static let chassisLabel     = Font.system(size: 13, weight: .semibold)
    /// 13/bold. The only uppercase token — chips, rarity word, seal. Never below 13pt.
    static let chassisLabelCaps = Font.system(size: 13, weight: .bold)
    /// 12/regular. Timestamps, footnotes, units.
    static let chassisCaption   = Font.system(size: 12, weight: .regular)
}

// MARK: - Style modifiers
//
// SwiftUI has no tracking on `Font`, so tracking, casing, numeric transitions and Dynamic
// Type ceilings are applied at the view. Always reach for these rather than composing
// `.font()` + `.tracking()` by hand — the caps and the character limits live here.

extension View {

    /// 13/semibold, +0.4pt. Sentence case — never uppercase this one.
    func chassisLabelStyle() -> some View {
        font(.chassisLabel).tracking(0.4)
    }

    /// 13/bold, +0.7pt, uppercased. The app's only uppercase treatment.
    /// Use for strings of 12 characters or fewer: nav title, feel words, the seal button.
    func chassisLabelCapsStyle() -> some View {
        font(.chassisLabelCaps).tracking(0.7).textCase(.uppercase)
    }

    /// The hero weight readout. Tracking −1.5, numeric transition, and a Dynamic Type ceiling
    /// so the number stays on one line while everything around it keeps scaling.
    func chassisHeroStyle() -> some View {
        font(.chassisHero)
            .tracking(-1.5)
            .contentTransition(.numericText())
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// 34/bold, tracking −0.8. Never truncates: it wraps instead.
    func chassisDisplayStyle() -> some View {
        font(.chassisDisplay)
            .tracking(-0.8)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 24/semibold, tracking −0.4. Wraps rather than truncating.
    func chassisTitleStyle() -> some View {
        font(.chassisTitle)
            .tracking(-0.4)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// 24/bold rounded, tracking −0.4. The earned voice; Forge only.
    func chassisTitleRoundedStyle() -> some View {
        font(.chassisTitleRounded)
            .tracking(-0.4)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// Prose at 17 with the 3pt line spacing the body tier is specified with.
    func chassisProse() -> some View {
        font(.chassisBody).lineSpacing(3)
    }

    /// Secondary prose at 15, same leading treatment.
    func chassisCalloutStyle() -> some View {
        font(.chassisCallout).lineSpacing(3)
    }

    /// The rest timer: 44 rounded tabular, animating digit-by-digit, ceiling-capped so the
    /// clock cannot wrap out of its capsule.
    func chassisTimerStyle() -> some View {
        font(.chassisTimer)
            .contentTransition(.numericText(countsDown: true))
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    /// A number that changes in place (tonnage, streak, XP) — tabular with a numeric roll.
    func chassisStatStyle() -> some View {
        font(.chassisStat).contentTransition(.numericText())
    }
}

// MARK: - Architecture contract names (architecture.md §6)

/// The frozen names the Store and Feature layers code against.
enum ChassisFont {
    /// Session name and screen titles.
    static let display: Font = .chassisDisplay
    static let title:   Font = .chassisTitle
    static let body:    Font = .chassisBody
    /// Affix labels, footers. Apply `.chassisLabelStyle()` for the tracking.
    static let label:   Font = .chassisLabel
    /// kg / reps — tabular figures.
    static let numeral: Font = .chassisNumber
}
