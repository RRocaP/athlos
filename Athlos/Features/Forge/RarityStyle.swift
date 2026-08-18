//  RarityStyle.swift — Chassis · Features/Forge
//  The rarity visual language, as one table.
//
//  A glance has to name the tier before a word is read. Five channels carry that, and they
//  escalate together so no single one has to shout:
//
//    tier        plate + wash          border            corner            name type
//    ----------- --------------------- ----------------- ----------------- ------------------
//    Unforged    card, grey 6%         hairline separator none              19/medium,  +0.0
//    Common      card, grey 8%         1pt @ 70%          none              19/semibold,+0.2
//    Rare        card, blue 12%        1pt @ 100%         2 brackets        19/semibold,+0.4
//    Epic        card, violet 15%      1.5pt @ 100%       4 brackets        19/bold,    +0.6
//    Legendary   lacquer, gold 6%+sheen 2pt sheen gradient 4 brackets +      24/bold rounded,
//                                                         4 fittings        +0.7, and a gold
//                                                         highlight round the rim every 3.6 s
//    Mythic      lacquer, ember 6%     2pt ember gradient 4 brackets +      24/heavy rounded,
//                + ember sheen         + ember rim that   4 fittings        +0.7, in foil, and
//                                      breathes, gilt                       the art itself is
//                                      highlight 5.3 s                      alive (MythicTreatment)
//
//  Colour is never invented here: every value is a `CH` token, optionally at an opacity.
//  Blue means Rare — the lime accent belongs to the app chrome and never appears on a plate.
//
//  CONTRAST (measured, sRGB, WCAG 2.1, against the *composited* plate — not the token):
//
//    tier        plate      textPrimary  textSecondary  textTertiary  name in tier colour
//    Unforged    #1F2228      14.59          7.79           4.69        14.59 (primary)
//    Common      #25292E      13.42          7.16           4.31         5.81
//    Rare        #232F3D      12.49          6.67           4.01         5.54
//    Epic        #332E44      11.86          6.33           3.81         5.09
//    Legendary   #3A2F18      12.03          6.42           3.87         8.33
//    Mythic      #3B2E1B      12.07          6.44           3.88         5.65 (ember stop),
//                                                                       10.97 (gilt stop)
//
//  `textTertiary` falls under 4.5:1 on every forged plate, so it is BANNED on a loot card:
//  `bodyInk` is the floor for every string, and it is `textSecondary` (6.33:1 worst case, at
//  Epic). The stat rail darkens its plate by 18% black, which only ever raises the ratio
//  (Epic rail #2A2638 → 7.16:1, Mythic rail #302616 → 7.25:1), and the hero well by 30%,
//  which carries no text at all.

import SwiftUI

enum RarityStyle {

    /// What happens at the four corners. The cheapest tier tell in the whole card: brackets
    /// appear before glow does, so Rare is readable on a plate that is barely tinted.
    enum CornerDetail {
        case none
        /// Top-leading and bottom-trailing only — a diagonal, so the card reads as directional.
        case diagonal
        /// All four.
        case all
        /// All four, plus the small filled kanamono fittings on the diagonal.
        case fittings
    }

    struct Spec {
        let plate: Color
        let wash: Color
        /// Legendary and Mythic: the tier's sheen (`RarityStyle.sheen`), laid over the
        /// lacquer at this opacity.
        let sheenOpacity: Double
        let strokeWidth: CGFloat
        let strokeOpacity: Double
        let corner: CornerDetail
        let cornerLength: CGFloat
        let glowRadius: CGFloat
        let glowOpacity: Double
        let nameFont: Font
        let nameWeight: Font.Weight
        let nameTracking: CGFloat
        /// Legendary and above: the highlight travelling the rim.
        let animatedEdge: Bool
        /// Mythic only: the ember rim, the living art, the foil name.
        let living: Bool
    }

    static func spec(_ r: Rarity) -> Spec {
        switch r {
        case .none:
            return Spec(plate: CH.bgCard, wash: CH.rarityWash(r), sheenOpacity: 0,
                        strokeWidth: Metrics.strokeWidth, strokeOpacity: 1,
                        corner: .none, cornerLength: 0,
                        glowRadius: 0, glowOpacity: 0,
                        nameFont: .chassisHeadline, nameWeight: .medium, nameTracking: 0,
                        animatedEdge: false, living: false)
        case .common:
            return Spec(plate: CH.bgCard, wash: CH.rarityWash(r), sheenOpacity: 0,
                        strokeWidth: Metrics.strokeWidth, strokeOpacity: 0.70,
                        corner: .none, cornerLength: 0,
                        glowRadius: 0, glowOpacity: 0,
                        nameFont: .chassisHeadline, nameWeight: .semibold, nameTracking: 0.2,
                        animatedEdge: false, living: false)
        case .rare:
            return Spec(plate: CH.bgCard, wash: CH.rarityWash(r), sheenOpacity: 0,
                        strokeWidth: Metrics.strokeWidth, strokeOpacity: 1,
                        corner: .diagonal, cornerLength: 13,
                        glowRadius: 0, glowOpacity: 0,
                        nameFont: .chassisHeadline, nameWeight: .semibold, nameTracking: 0.4,
                        animatedEdge: false, living: false)
        case .epic:
            return Spec(plate: CH.bgCard, wash: CH.rarityWash(r), sheenOpacity: 0,
                        strokeWidth: 1.5, strokeOpacity: 1,
                        corner: .all, cornerLength: 15,
                        glowRadius: CH.rarityGlowRadius(r), glowOpacity: CH.rarityGlowOpacity(r),
                        nameFont: .chassisHeadline, nameWeight: .bold, nameTracking: 0.6,
                        animatedEdge: false, living: false)
        case .legendary:
            // The lacquer plate stays lacquer. A 16% gold wash turns it brown and drops body
            // text to 4.84:1; 6% plus the sheen keeps it black-and-gold at 6.42:1.
            return Spec(plate: CH.lacquer, wash: CH.rarityLegendary.opacity(0.06),
                        sheenOpacity: 0.05,
                        strokeWidth: 2, strokeOpacity: 1,
                        corner: .fittings, cornerLength: 17,
                        glowRadius: CH.rarityGlowRadius(r), glowOpacity: CH.rarityGlowOpacity(r),
                        nameFont: .chassisTitleRounded, nameWeight: .bold, nameTracking: 0.7,
                        animatedEdge: true, living: false)
        case .mythic:
            // The same lacquer, one degree hotter: the wash and the sheen are ember, the rim
            // is a hair longer, and the plate is alive. Contrast holds — 6.44:1 for body ink.
            return Spec(plate: CH.lacquer, wash: CH.rarityMythic.opacity(0.06),
                        sheenOpacity: 0.06,
                        strokeWidth: 2, strokeOpacity: 1,
                        corner: .fittings, cornerLength: 19,
                        glowRadius: CH.rarityGlowRadius(r), glowOpacity: CH.rarityGlowOpacity(r),
                        nameFont: .chassisTitleRounded, nameWeight: .heavy, nameTracking: 0.7,
                        animatedEdge: true, living: true)
        }
    }

    /// The gradient laid over the lacquer at the two top tiers: gold, then ember.
    static func sheen(_ r: Rarity) -> LinearGradient {
        r == .mythic ? CH.mythicEmber : CH.legendarySheen
    }

    // MARK: Ink

    /// The name. An unforged piece has no tier colour to borrow, so it takes plain ink —
    /// a locked card must not look like a dim Common.
    static func nameInk(_ r: Rarity) -> Color {
        r == .none ? CH.textPrimary : CH.rarity(r)
    }

    /// **The lightest ink any string on a loot card may use.** See the measured table above:
    /// `textTertiary` fails 4.5:1 on all four forged plates.
    static let bodyInk = CH.textSecondary

    /// Numbers and the piece name's neighbours.
    static let strongInk = CH.textPrimary

    /// The inner panel the stat rows sit on. Black, so it darkens every plate identically
    /// and can only improve the ratios above.
    static let railFill = Color.black.opacity(0.18)

    /// The hero art well. Non-text.
    static let wellFill = Color.black.opacity(0.30)

    /// Hairline around the rail and the well.
    static func rimStroke(_ r: Rarity) -> Color {
        r == .none ? CH.separator : CH.rarity(r).opacity(0.22)
    }

    // MARK: Copy

    /// The tier word for the chip. An unforged piece says so rather than saying nothing.
    static func tierWord(_ r: Rarity) -> String { r.lootLabel ?? "Unforged" }
}
