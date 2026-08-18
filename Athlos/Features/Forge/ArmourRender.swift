//  ArmourRender.swift — Chassis · Features/Forge
//
//  Bitmap hero art for the armour, generated as ARPG loot renders and packed into
//  Armour.xcassets. The vector art in ArmourArt.swift is NOT replaced: it still owns the
//  reveal's line-draw animation, the small slot icons, and per-rarity tinting — none of
//  which a bitmap can do. This is purely the "hero render" path.

import SwiftUI

extension Rarity {
    /// The tier the art is drawn at. Both the bitmaps and the vector stop at IV: Mythic wears
    /// the tōsei-gusoku under the living treatment (MythicTreatment.swift), not a fifth plate.
    var artTier: Int { min(rawValue, 4) }
}

enum ArmourRender {

    /// Asset names are `<slot>-<tier>`; the model's slot cases differ from the art's filenames.
    private static func assetName(_ slot: ArmourSlot, _ rarity: Rarity) -> String? {
        guard rarity != .none else { return nil }          // unforged has no render
        let stem: String
        switch slot {
        case .men:   stem = "kabuto"
        case .dou:   stem = "do"
        case .tare:  stem = "kusazuri"
        case .koteL, .koteR: stem = "kote"                 // one sleeve, mirrored for the right
        case .sune:  stem = "suneate"
        }
        return "\(stem)-\(rarity.artTier)"
    }

    static func image(_ slot: ArmourSlot, _ rarity: Rarity) -> Image? {
        guard let name = assetName(slot, rarity),
              UIImage(named: name) != nil else { return nil }
        return Image(name)
    }

    static func isMirrored(_ slot: ArmourSlot) -> Bool { slot == .koteR }
}

/// Hero render for a single piece, falling back to the vector art when no bitmap exists
/// (unforged slots, or a missing asset — never show an empty frame). At Mythic the render
/// is the tier-IV plate, alive.
struct ArmourHeroView: View {
    let slot: ArmourSlot
    let rarity: Rarity
    var body: some View {
        if rarity == .mythic, let img = ArmourRender.image(slot, rarity) {
            MythicLivingArt(image: img, mirrored: ArmourRender.isMirrored(slot))
        } else if let img = ArmourRender.image(slot, rarity) {
            img.resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .scaleEffect(x: ArmourRender.isMirrored(slot) ? -1 : 1, y: 1)
                .accessibilityHidden(true)
        } else {
            ArmourPieceView(slot: slot, rarity: rarity)
        }
    }
}
