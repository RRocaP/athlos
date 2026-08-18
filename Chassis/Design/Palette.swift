//  Palette.swift
//  Chassis — colour tokens.
//
//  Authority: scratchpad/swift/design.md §3. Every value here is measured, not chosen by eye;
//  the WCAG ratios in the comments were computed, not estimated. Do not edit a hex without
//  re-running the contrast pass.
//
//  Dark only, by explicit decision (design.md §3.6). Info.plist carries
//  UIUserInterfaceStyle = Dark and the root forces .dark, so every colour below is a flat
//  sRGB literal rather than an asset-catalogue light/dark pair. No view may branch on
//  \.colorScheme.

import SwiftUI

// MARK: - Hex initialiser

extension Color {
    /// `Color(hex: 0xBEF264)`. sRGB, no colour-space guessing.
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red:   Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >>  8) & 0xFF) / 255,
                  blue:  Double( hex        & 0xFF) / 255,
                  opacity: alpha)
    }
}

// MARK: - CH — the token namespace

/// The palette. Short name because it appears on nearly every line of view code.
/// `ChassisColor` (below) is the same set under the architecture-contract names.
enum CH {

    // MARK: Surfaces
    //
    // Cool deep neutral grey, hue ≈ 220°, chroma near zero. Elevation is a real ladder of
    // four surfaces reinforced by a hairline — never by colour temperature alone.
    //
    //   bgElevated on bgBase   1.08
    //   bgCard     on bgBase   1.17
    //   bgCard     on bgElevated 1.08
    //   separator  on bgCard   1.31
    //   stroke     on bgCard   3.53   (clears the 3:1 non-text minimum)

    /// Page ground. True near-black for OLED.
    static let bgBase     = Color(hex: 0x0B0C0E)
    /// Sticky headers, tab-bar backing, inline groups.
    static let bgElevated = Color(hex: 0x14161A)
    /// Cards, set rows, the workout card.
    static let bgCard     = Color(hex: 0x1B1E23)
    /// Inset fields — the weight/reps entry wells.
    static let bgWell     = Color(hex: 0x0F1114)
    /// Sheets and popovers. Same value as `bgCard`, by design.
    static let bgSheet    = Color(hex: 0x1B1E23)
    /// Pressed/selected state of a card; floating timer chip backing.
    static let bgRaised   = Color(hex: 0x242830)

    /// Hairlines and decorative dividers. Non-interactive only.
    static let separator  = Color(hex: 0x2E333A)
    /// Border of anything tappable. 3.53:1 on `bgCard`.
    static let stroke     = Color(hex: 0x6B7480)

    // MARK: Text
    //
    //                     on bgBase | on bgElevated | on bgCard | on bgWell
    //   textPrimary          17.92        16.58         15.30       17.31
    //   textSecondary         9.56         8.85          8.17        9.24
    //   textTertiary          5.76         5.33          4.92        5.07
    //   textQuaternary        3.18         2.95          2.72        3.08   ← non-text only

    static let textPrimary    = Color(hex: 0xF3F5F8)
    static let textSecondary  = Color(hex: 0xAEB6C1)
    /// The floor for real text — and only ever at 13pt semibold or larger.
    static let textTertiary   = Color(hex: 0x838C99)
    /// **NON-TEXT ONLY.** Unforged armour silhouettes, disabled glyph strokes, empty-state
    /// line art. Never a string: it does not clear 4.5:1 on any surface.
    static let textQuaternary = Color(hex: 0x5A6270)

    // MARK: Accent & semantics
    //
    // The accent lives outside the loot ladder's hue range entirely (yellow-green ≈ 90°
    // against grey → blue → violet → gold), so "act now" and "you earned a rarity" can
    // never be confused. It doubles as the success/logged colour: there is no second green.

    /// Primary action, success, logged. 14.98:1 on `bgBase`, 12.79:1 on `bgCard`.
    static let accent     = Color(hex: 0xBEF264)
    /// Pressed state of an accent fill.
    static let accentDeep = Color(hex: 0xA3E635)
    /// Wash behind accent text; focused-well fill.
    static let accentWash = Color(hex: 0xBEF264, alpha: 0.12)
    /// Ink on any accent fill. 14.98:1 — the largest legibility jump in the redesign.
    static let onAccent   = Color(hex: 0x0B0C0E)

    /// Amber — hold. Flat coach-chip text or a flat 1pt border. **Never inside the Forge.**
    static let warning    = Color(hex: 0xFFB020)
    /// Red as text. 5.68:1 on `bgCard`.
    static let danger     = Color(hex: 0xFF6259)
    /// Red as a fill (also the Grind feel). 5.95:1 with `onAccent` ink.
    static let dangerFill = Color(hex: 0xFF4D3D)
    /// Blue — deload, lighter week, the Smooth feel.
    static let info       = Color(hex: 0x6EC7FF)

    // MARK: The loot ladder
    //
    // Five tiers. The escalation is chroma + material, not hue drift — Legendary at 12.40:1
    // is the brightest thing in the app, and Mythic above it is not brighter but *hotter*:
    // the same lacquer and gilt, with the ember in it. Mythic and Legendary are the only two
    // tokens permitted a gradient, and Mythic is the only one permitted to move.
    //
    // `rarityLegendary` and `warning` are the closest pair in the palette; `rarityMythic`
    // sits between `danger` (hue 3°) and `warning` (39°) at 21°. All three loot colours are
    // disambiguated by context and material: `warning` and `danger` are always flat, the two
    // top tiers never appear without the lacquer plate and the sheen. Do not use `warning`
    // or `danger` inside the Forge; do not use `rarityLegendary` or `rarityMythic` outside it.

    static let rarityCommon    = Color(hex: 0x9AA4B2)   // 6.63 on bgCard
    static let rarityRare      = Color(hex: 0x5EA8FF)   // 6.78
    static let rarityEpic      = Color(hex: 0xB98CFF)   // 6.57
    static let rarityLegendary = Color(hex: 0xFFC53D)   // 10.59
    /// Ember. 7.16 on bgCard, 8.38 on bgBase, 7.30 on lacquer; 5.65 on the composited
    /// Mythic plate (RarityStyle.swift). Vermilion-orange, not red: 1.26:1 from `danger`.
    static let rarityMythic    = Color(hex: 0xFF8A4C)
    /// The specular on gold — the centre stop of both sheens and the Mythic sweep.
    /// 14.19 on lacquer. Never a fill on its own.
    static let gilt            = Color(hex: 0xFFE9A8)
    /// Lacquer plate behind a rank-4 and rank-5 loot card.
    static let lacquer         = Color(hex: 0x221B0E)

    /// Rank 1…5. Anything else falls back to Common.
    static func rarity(_ rank: Int) -> Color {
        switch rank {
        case 2:  return rarityRare
        case 3:  return rarityEpic
        case 4:  return rarityLegendary
        case 5:  return rarityMythic
        default: return rarityCommon
        }
    }

    /// Tinted fill behind a loot card at `rank`. Alpha rises with the tier.
    static func rarityWash(_ rank: Int) -> Color {
        switch rank {
        case 2:  return Color(hex: 0x5EA8FF, alpha: 0.12)
        case 3:  return Color(hex: 0xB98CFF, alpha: 0.15)
        case 4:  return Color(hex: 0xFFC53D, alpha: 0.16)
        case 5:  return Color(hex: 0xFF8A4C, alpha: 0.16)
        default: return Color(hex: 0x9AA4B2, alpha: 0.08)
        }
    }

    /// The Legendary sheen. Gold with the specular through it.
    static let legendarySheen = LinearGradient(
        colors: [Color(hex: 0xFFC53D), Color(hex: 0xFFE9A8), Color(hex: 0xFFC53D)],
        startPoint: UnitPoint(x: 0.0, y: 0.42),   // ≈ 12° off horizontal
        endPoint:   UnitPoint(x: 1.0, y: 0.58)
    )

    /// The Mythic sheen: the same specular, laid through ember instead of gold. Same angle,
    /// so the two top tiers read as one material at two temperatures.
    static let mythicEmber = LinearGradient(
        colors: [rarityMythic, gilt, rarityMythic],
        startPoint: UnitPoint(x: 0.0, y: 0.42),
        endPoint:   UnitPoint(x: 1.0, y: 0.58)
    )

    // MARK: Feel scale
    //
    // Smooth → Solid → Hard → Grind is a deliberate cool→hot ramp that reuses the semantic
    // tokens rather than inventing four more colours.

    /// 0 = Smooth, 1 = Solid, 2 = Hard, 3+ = Grind.
    static func feel(_ f: Int) -> Color {
        switch f {
        case 0:  return info
        case 1:  return accent
        case 2:  return warning
        default: return dangerFill
        }
    }
}

// MARK: - Model-typed convenience

extension CH {
    /// `Feel` → its ramp colour. Uses the model's own ordering; no parallel table.
    static func feel(_ f: Feel) -> Color { feel(f.severity) }

    /// `Rarity` → its ladder colour. `.none` is a *locked* piece, so it takes the
    /// non-text silhouette grey rather than a tier colour.
    static func rarity(_ r: Rarity) -> Color {
        r == .none ? textQuaternary : rarity(r.rawValue)
    }

    static func rarityWash(_ r: Rarity) -> Color {
        r == .none ? Color(hex: 0x5A6270, alpha: 0.06) : rarityWash(r.rawValue)
    }

    /// Stroke width for a loot card at this tier (design.md §4). Mythic carries the same 2pt
    /// the Forge's own plate gives Legendary: at the top the rim is an edge, not an outline.
    static func rarityStrokeWidth(_ r: Rarity) -> CGFloat {
        r.rawValue >= 5 ? 2 : (r.rawValue >= 3 ? 1.5 : 1)
    }

    /// Outer-glow radius for a loot card, or 0 where the tier gets no glow.
    static func rarityGlowRadius(_ r: Rarity) -> CGFloat {
        switch r {
        case .epic:      return 18
        case .legendary: return 28
        case .mythic:    return 34
        default:         return 0
        }
    }

    /// Outer-glow opacity to pair with `rarityGlowRadius`.
    static func rarityGlowOpacity(_ r: Rarity) -> Double {
        switch r {
        case .epic:      return 0.22
        case .legendary: return 0.26
        case .mythic:    return 0.30
        default:         return 0
        }
    }
}

// MARK: - Architecture contract names (architecture.md §6)

/// The frozen names the Store and Feature layers code against. One set of values, two
/// vocabularies — `CH` is the working shorthand, `ChassisColor` is the contract.
enum ChassisColor {
    static let ground        = CH.bgBase
    static let surface       = CH.bgCard
    static let surfaceRaised = CH.bgRaised

    static let ink      = CH.textPrimary
    static let inkMuted = CH.textSecondary
    static let inkFaint = CH.textTertiary

    static let accent   = CH.accent
    static let warn     = CH.warning
    static let positive = CH.accent          // success is the accent. There is no second green.

    static func rarity(_ r: Rarity) -> Color { CH.rarity(r) }
    static func feel(_ f: Feel) -> Color     { CH.feel(f) }
}
