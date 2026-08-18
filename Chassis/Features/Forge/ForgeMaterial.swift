//  ForgeMaterial.swift — Chassis · Features/Forge
//  How a tier is *made*, as opposed to what colour it is.
//
//  Colour is not owned here. `CH.rarity`, `CH.rarityWash`, `CH.lacquer` and the two
//  sheens are the design system's (design.md §3.5) and this file never invents a hex.
//  What it adds is the material treatment the loot ladder needs and a palette cannot
//  express: the fill behind a stroke, the shallow aura behind a reveal, and the stroke
//  weight that makes tiers IV and V read as mass. Tier V's *movement* is MythicTreatment's.

import SwiftUI

enum ForgeMaterial {

    /// The fill layer behind the stroke. Opacity climbs with the tier — tier I has no fill
    /// at all, which is why hemp reads as cloth and lacquer reads as plate.
    static func fill(_ rarity: Rarity) -> Color {
        switch rarity {
        case .none:      return .clear
        case .common:    return CH.rarityCommon.opacity(0.10)
        case .rare:      return CH.rarityRare.opacity(0.22)
        case .epic:      return CH.rarityEpic.opacity(0.30)
        case .legendary: return CH.lacquer                 // warm black lacquer, opaque
        case .mythic:    return CH.lacquer                 // the same plate, lit differently
        }
    }

    /// The stroke layer: edges and lacing. This is the layer that animates on `trim`.
    static func edge(_ rarity: Rarity) -> Color {
        rarity == .none ? CH.textQuaternary : CH.rarity(rarity)
    }

    /// Tiers IV and V carry a heavier rim so the plate has an edge rather than an outline.
    static func strokeWidth(_ rarity: Rarity, base: CGFloat) -> CGFloat {
        rarity >= .legendary ? base * 1.15 : base
    }

    /// Behind the piece on the reveal card. Deliberately shallow — a glow, not a beam of
    /// light. Refusing the beam is the whole reason this reads as craft and not as a slot
    /// machine.
    static func aura(_ rarity: Rarity) -> RadialGradient { aura(rarity, endRadius: 200) }

    /// The same aura sized to its container. The reveal stage is 200pt across; the loot
    /// card's hero well is a quarter of that, and an aura tuned for the stage reads as flat
    /// fog inside the well.
    static func aura(_ rarity: Rarity, endRadius: CGFloat) -> RadialGradient {
        let c = CH.rarity(rarity)
        let peak: Double = rarity == .mythic ? 0.26
                         : (rarity.rawValue >= 3 ? 0.20 : (rarity == .none ? 0 : 0.12))
        return RadialGradient(colors: [c.opacity(peak), c.opacity(0)],
                              center: .center,
                              startRadius: max(2, endRadius * 0.02),
                              endRadius: endRadius)
    }
}
