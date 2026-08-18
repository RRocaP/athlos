//  ArmourFigure.swift — Chassis · Features/Forge
//  The composed views over `ArmourArt`: one slot, or the whole six-slot figure.

import SwiftUI

/// One rendered slot.
///
/// `drawProgress < 1` trims the stroke layer — that is the "being forged" state the reveal
/// animates. Rank 0 draws the bare anatomy stub, never the tier-I garment in grey: forging
/// the first six pieces must look like six things being *made*, not six lights turning on.
struct ArmourPieceView: View {
    let slot: ArmourSlot
    let rarity: Rarity
    var cropped: Bool = false
    var drawProgress: CGFloat = 1
    var strokeWidth: CGFloat = 1.6
    /// Drawn faint, one tier ahead of where the slot actually is. Never a real state.
    var ghost: Bool = false

    private var edge: Color {
        ghost ? CH.rarity(rarity).opacity(0.24) : ForgeMaterial.edge(rarity)
    }

    var body: some View {
        ZStack {
            if rarity != .none, !ghost {
                ArmourPieceShape(slot: slot, rarity: rarity, layer: .fill, cropped: cropped)
                    .fill(ForgeMaterial.fill(rarity))
                    .opacity(Double(drawProgress))
            }
            ArmourPieceShape(slot: slot, rarity: rarity, layer: .stroke, cropped: cropped)
                .trim(from: 0, to: drawProgress)
                .stroke(edge,
                        style: StrokeStyle(lineWidth: ForgeMaterial.strokeWidth(rarity, base: strokeWidth),
                                           lineCap: .round, lineJoin: .round))
        }
        .drawingGroup(opaque: false)
        .accessibilityHidden(true)
    }
}

/// The six-slot figure. Every slot carries its own rank, so a mixed set renders honestly —
/// which is the entire point of the floor rule: the set tier is the weakest piece.
struct ArmourFigureView: View {
    let ranks: [ArmourSlot: Rarity]
    /// Draw exactly one slot, cropped to its own box. Used by icon wells and the reveal stage.
    var only: ArmourSlot? = nil
    /// One slot previewed a tier above where it stands, faintly, behind itself.
    var ghostSlot: ArmourSlot? = nil
    var strokeWidth: CGFloat = 1.6
    var drawProgress: CGFloat = 1

    private func rank(_ s: ArmourSlot) -> Rarity { ranks[s] ?? .none }

    /// The set is only as good as its weakest piece — the same rule the copy states — so the
    /// hero render shows the floor tier. Individual slots are read from the list below it.
    private var setFloor: Rarity {
        ArmourSlot.allCases.map(rank).min(by: { $0.rawValue < $1.rawValue }) ?? .none
    }

    var body: some View {
        ZStack {
            if let only, drawProgress >= 1, rank(only) == .mythic,
               let img = ArmourRender.image(only, .mythic) {
                // A Mythic piece, drawn in: the line drawing gives way to the plate, alive.
                MythicLivingArt(image: img, mirrored: ArmourRender.isMirrored(only))
            } else if let only {
                ArmourPieceView(slot: only, rarity: rank(only), cropped: true,
                                drawProgress: drawProgress, strokeWidth: strokeWidth)
            } else if drawProgress >= 1, setFloor != .none,
                      UIImage(named: "figure-\(setFloor.artTier)") != nil {
                // Full-set hero render. Vector still owns the reveal's draw-in (drawProgress < 1).
                if setFloor == .mythic {
                    MythicLivingArt(image: Image("figure-\(setFloor.artTier)"))
                } else {
                    Image("figure-\(setFloor.artTier)")
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                }
            } else {
                ForEach(ArmourSlot.allCases) { slot in
                    if slot == ghostSlot, let ahead = rank(slot).next {
                        ArmourPieceView(slot: slot, rarity: ahead,
                                        strokeWidth: strokeWidth, ghost: true)
                    }
                    ArmourPieceView(slot: slot, rarity: rank(slot),
                                    drawProgress: drawProgress, strokeWidth: strokeWidth)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var label: String {
        if let only {
            let piece = ArmourCatalogue.piece(only)
            let r = rank(only)
            if let tier = r.shortName { return "\(piece.name), \(tier)" }
            return "\(piece.name), unforged"
        }
        let forged = ArmourSlot.allCases.filter { rank($0) != .none }.count
        let floor = ArmourSlot.allCases.map { rank($0) }.min() ?? .none
        let set = floor.tierName ?? "Unforged"
        return "\(set) set. \(forged) of six pieces forged."
    }
}
