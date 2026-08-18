//  ArmourArt.swift — Chassis · Features/Forge
//  The armour, drawn. Pure `Path` geometry in one 200 × 320 space, four tiers × six slots,
//  two layers each. No bitmaps, no SF Symbols, no images anywhere in this file.
//
//  The point of the file is that the **silhouette and the construction** change per tier,
//  not the colour:
//    I   cloth gi      soft closed body, drape folds, sashiko stitch runs, cord knots,
//                      frayed hems. Nothing straight, nothing hard, no rivet anywhere.
//    II  reinforced    lacquered leather panels laid OVER the cloth and lashed on with
//                      crossed cord and rivet rows. The cloth is still visible underneath.
//    III lamellar      the panels dissolve into hundreds of kozane on odoshi lacing and the
//                      silhouette WIDENS — shikoro flares, sode appear, the hem swings.
//    IV  tōsei-gusoku  the lattice collapses into solid plate: chamfered lames, a menpo
//                      mask, a maedate crest, sode wings. Widest silhouette, hardest edge.
//
//  Material depth, with vector only and no gradients available through `Shape`:
//    · the FILL layer is solid mass carrying reverse-wound sub-paths, which the non-zero
//      winding rule punches out as holes — grooves, rivet sinks and the gaps between
//      scales. Against the near-black ground those holes ARE the inner shadow.
//    · the STROKE layer carries the outer contour, the construction (lashings, lacing,
//      stitching) and a specular contour offset inward along the top-left of every plate,
//      which is the edge highlight a light source would leave.
//  Both layers are one `Path` each, so the whole piece is two draw calls under
//  `drawingGroup`, not a stack of blurred views.
//
//  The read at a glance is therefore cloth → strapped → grain → mass, which survives being
//  34 pt tall in a list row. Four colour swatches do not.

import SwiftUI

// MARK: - the shared anatomy

/// Every path is authored in one 200 × 320 space and aspect-fitted into whatever
/// rect it is handed, so the six slots always meet at the seams and a slot crop is
/// just a smaller source rect. No bitmaps anywhere in this file.
enum ArmourGrid {
    static let box = CGRect(x: 0, y: 0, width: 200, height: 320)

    // head y0...88 · shoulders y72 span 50...150 · hem y152 · waist 70...130
    // arms x30...78 and x122...170, y76...200 · legs y198...312

    /// Per-slot crop, so a 34 pt well shows a helm and not a whole figure. The boxes are
    /// sized for the TIER IV silhouette — the widest one — because a crop tuned to tier I
    /// clips the sode and the shikoro off the only tier anybody wants to look at.
    static func crop(_ slot: ArmourSlot) -> CGRect {
        switch slot {
        case .men:   return CGRect(x: 50,  y: -4,  width: 100, height: 100)
        case .dou:   return CGRect(x: 46,  y: 58,  width: 108, height: 112)
        case .tare:  return CGRect(x: 52,  y: 144, width: 96,  height: 94)
        // the sleeves crop to the forearm, not the whole arm: a 58 x 140 crop scales
        // to a stick in a 46 pt well and the tier stops being readable
        case .koteL: return CGRect(x: 28,  y: 110, width: 52,  height: 96)
        case .koteR: return CGRect(x: 120, y: 110, width: 52,  height: 96)
        case .sune:  return CGRect(x: 62,  y: 194, width: 76,  height: 124)
        }
    }

    static func fit(_ source: CGRect, into rect: CGRect) -> CGAffineTransform {
        let s = min(rect.width / source.width, rect.height / source.height)
        let w = source.width * s, h = source.height * s
        return CGAffineTransform(translationX: rect.minX + (rect.width - w) / 2,
                                 y: rect.minY + (rect.height - h) / 2)
            .scaledBy(x: s, y: s)
            .translatedBy(x: -source.minX, y: -source.minY)
    }
}

enum ArtLayer { case fill, stroke }

// MARK: - primitives

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func rounded(_ r: CGRect, _ c: CGFloat) -> Path {
    Path(roundedRect: r, cornerRadius: c)
}

private func line(_ a: CGPoint, _ b: CGPoint) -> Path {
    var p = Path(); p.move(to: a); p.addLine(to: b); return p
}

/// A closed polygon in the order given. Author these CLOCKWISE (in y-down space) so the
/// hole primitives below can cut into them.
private func poly(_ pts: [CGPoint]) -> Path {
    var p = Path()
    guard let first = pts.first else { return p }
    p.move(to: first)
    for q in pts.dropFirst() { p.addLine(to: q) }
    p.closeSubpath()
    return p
}

// MARK: material depth — reverse-wound sub-paths punch holes under the non-zero rule

/// A rectangular groove. Wound anticlockwise, so added to a clockwise mass it becomes a
/// void rather than more mass: this is the inner shadow, and it costs one sub-path.
private func groove(_ r: CGRect) -> Path {
    var p = Path()
    p.move(to: pt(r.minX, r.minY))
    p.addLine(to: pt(r.minX, r.maxY))
    p.addLine(to: pt(r.maxX, r.maxY))
    p.addLine(to: pt(r.maxX, r.minY))
    p.closeSubpath()
    return p
}

/// A sunk rivet hole. An octagon rather than an ellipse so the winding is explicit and the
/// cost is eight line segments — at 2 units across nobody can tell.
private func sink(_ c: CGPoint, _ radius: CGFloat) -> Path {
    var p = Path()
    let k = radius * 0.7071
    let ring = [pt(c.x, c.y - radius), pt(c.x - k, c.y - k), pt(c.x - radius, c.y),
                pt(c.x - k, c.y + k), pt(c.x, c.y + radius), pt(c.x + k, c.y + k),
                pt(c.x + radius, c.y), pt(c.x + k, c.y - k)]
    p.move(to: ring[0])
    for q in ring.dropFirst() { p.addLine(to: q) }
    p.closeSubpath()
    return p
}

/// Rivet heads: proud on the stroke layer, sunk on the fill layer.
private func rivetRow(from x0: CGFloat, to x1: CGFloat, y: CGFloat,
                      count: Int, radius: CGFloat, sunk: Bool) -> Path {
    var p = Path()
    guard count > 0 else { return p }
    let step = count == 1 ? 0 : (x1 - x0) / CGFloat(count - 1)
    for i in 0..<count {
        let c = pt(count == 1 ? (x0 + x1) / 2 : x0 + step * CGFloat(i), y)
        if sunk { p.addPath(sink(c, radius)) }
        else { p.addEllipse(in: CGRect(x: c.x - radius, y: c.y - radius,
                                       width: radius * 2, height: radius * 2)) }
    }
    return p
}

// MARK: cloth vocabulary — tier I only

/// Sashiko: a run of short stitches. Tier I's texture is dashes, never a solid line.
private func stitchRun(_ a: CGPoint, _ b: CGPoint, stitches: Int) -> Path {
    var p = Path()
    guard stitches > 0 else { return p }
    let dx = (b.x - a.x) / CGFloat(stitches * 2 - 1)
    let dy = (b.y - a.y) / CGFloat(stitches * 2 - 1)
    for i in 0..<stitches {
        let s = CGFloat(i * 2)
        p.addPath(line(pt(a.x + dx * s, a.y + dy * s),
                       pt(a.x + dx * (s + 1), a.y + dy * (s + 1))))
    }
    return p
}

/// A cord knot with two tails. Cloth is held on by these and by nothing else.
private func knot(at c: CGPoint, span: CGFloat) -> Path {
    var p = Path()
    p.addPath(line(pt(c.x - span, c.y), pt(c.x - 2.4, c.y)))
    p.addPath(line(pt(c.x + 2.4, c.y), pt(c.x + span, c.y)))
    p.move(to: pt(c.x - 2.4, c.y - 0.4))
    p.addQuadCurve(to: pt(c.x, c.y + 1.2), control: pt(c.x - 2.2, c.y + 3))
    p.addQuadCurve(to: pt(c.x + 2.4, c.y - 0.4), control: pt(c.x + 2.2, c.y + 3))
    p.move(to: pt(c.x + 0.6, c.y + 1))
    p.addQuadCurve(to: pt(c.x + 3.4, c.y + 7), control: pt(c.x + 3.2, c.y + 3.6))
    return p
}

/// A cut hem. Cloth ends in threads; leather ends in a straight edge; plate ends in a bevel.
private func fray(from x0: CGFloat, to x1: CGFloat, y: CGFloat, depth: CGFloat, teeth: Int) -> Path {
    var p = Path()
    guard teeth > 0, x1 > x0 else { return p }
    let step = (x1 - x0) / CGFloat(teeth)
    p.move(to: pt(x0, y))
    for i in 0..<teeth {
        let x = x0 + step * (CGFloat(i) + 0.5)
        p.addLine(to: pt(x, y + depth * (i.isMultiple(of: 2) ? 1 : 0.6)))
        p.addLine(to: pt(x0 + step * CGFloat(i + 1), y))
    }
    return p
}

// MARK: leather vocabulary — tier II only

/// Crossed cord lashing. This is how tier II holds a hard thing onto a soft thing, and it is
/// the single fastest way to read "reinforced" rather than "recoloured".
private func lashing(in r: CGRect, crosses: Int) -> Path {
    var p = Path()
    guard crosses > 0, r.height > 0 else { return p }
    let step = r.height / CGFloat(crosses)
    for i in 0..<crosses {
        let y0 = r.minY + step * CGFloat(i) + 1
        let y1 = y0 + step - 2
        p.addPath(line(pt(r.minX, y0), pt(r.maxX, y1)))
        p.addPath(line(pt(r.maxX, y0), pt(r.minX, y1)))
    }
    return p
}

/// Lacquered leather lames laid across cloth, as filled bars.
private func lames(in r: CGRect, count: Int, thickness: CGFloat) -> Path {
    var p = Path()
    guard count > 0 else { return p }
    let step = r.height / CGFloat(count)
    for i in 0..<count {
        let y = r.minY + step * (CGFloat(i) + 0.5) - thickness / 2
        p.addPath(rounded(CGRect(x: r.minX, y: y, width: r.width, height: thickness),
                          thickness * 0.35))
    }
    return p
}

// MARK: scale vocabulary — tier III only

/// Kozane: rows of individual scales, every other row offset half a cell. Tier III's whole
/// identity is that this is many small shapes where tier IV is one big one.
private func kozane(in r: CGRect, rows: Int, cols: Int, gap: CGFloat = 1.2) -> Path {
    var p = Path()
    guard rows > 0, cols > 0, r.width > 0, r.height > 0 else { return p }
    let ch = r.height / CGFloat(rows)
    let cw = r.width / CGFloat(cols)
    for row in 0..<rows {
        let offset = row.isMultiple(of: 2) ? 0 : cw / 2
        for col in 0..<cols {
            let x = r.minX + CGFloat(col) * cw + offset
            guard x + cw - gap <= r.maxX + 0.5 else { continue }
            let cell = CGRect(x: x + gap / 2, y: r.minY + CGFloat(row) * ch + gap / 2,
                              width: max(cw - gap, 0.5), height: max(ch - gap, 0.5))
            // each scale is a shield: square shoulders, rounded foot, so a row of them
            // reads as overlapping plates rather than as a chequerboard
            let f = min(cell.width, cell.height) * 0.42
            p.move(to: pt(cell.minX, cell.minY))
            p.addLine(to: pt(cell.maxX, cell.minY))
            p.addLine(to: pt(cell.maxX, cell.maxY - f))
            p.addQuadCurve(to: pt(cell.midX, cell.maxY), control: pt(cell.maxX, cell.maxY))
            p.addQuadCurve(to: pt(cell.minX, cell.maxY - f), control: pt(cell.minX, cell.maxY))
            p.closeSubpath()
        }
    }
    return p
}


/// Odoshi: the vertical silk lacing that holds the scales.
private func odoshi(in r: CGRect, columns: Int) -> Path {
    var p = Path()
    guard columns > 1 else { return p }
    for i in 1..<columns {
        let x = r.minX + r.width * CGFloat(i) / CGFloat(columns)
        p.addPath(line(pt(x, r.minY), pt(x, r.maxY)))
    }
    return p
}

// MARK: plate vocabulary — tier IV only

/// A chamfered plate. Corners cut rather than rounded: lacquered iron does not radius.
private func plate(_ r: CGRect, chamfer c: CGFloat) -> Path {
    poly([pt(r.minX + c, r.minY), pt(r.maxX - c, r.minY), pt(r.maxX, r.minY + c),
          pt(r.maxX, r.maxY - c), pt(r.maxX - c, r.maxY), pt(r.minX + c, r.maxY),
          pt(r.minX, r.maxY - c), pt(r.minX, r.minY + c)])
}

/// The horizontal shadow grooves between solid lames. Anticlockwise — these are voids.
private func lameGrooves(in r: CGRect, count: Int, width: CGFloat = 1.6) -> Path {
    var p = Path()
    guard count > 1 else { return p }
    let step = r.height / CGFloat(count)
    for i in 1..<count {
        p.addPath(groove(CGRect(x: r.minX + 1.5, y: r.minY + step * CGFloat(i) - width / 2,
                                width: r.width - 3, height: width)))
    }
    return p
}

/// The specular edge: a contour offset inside the top-left of a plate, which is where a
/// single light source leaves its highlight. Two segments, drawn on the stroke layer.
private func specular(_ pts: [CGPoint]) -> Path {
    var p = Path()
    guard let first = pts.first else { return p }
    p.move(to: first)
    for q in pts.dropFirst() { p.addLine(to: q) }
    return p
}

// MARK: - the art

enum ArmourArt {

    /// Bare anatomy for an unforged slot. Never the tier-I garment in grey.
    ///
    /// This is a *body*, not a stick figure: closed outlines with a real deltoid, elbow,
    /// pelvis and knee. An unforged set has to look like a person waiting to be armoured,
    /// because the whole reward is watching mass accumulate on top of it.
    static func silhouette(_ slot: ArmourSlot) -> Path {
        var p = Path()
        switch slot {
        case .men:
            p.move(to: pt(78, 32))
            p.addCurve(to: pt(122, 32), control1: pt(78, 8), control2: pt(122, 8))
            p.addLine(to: pt(120, 44))
            p.addQuadCurve(to: pt(100, 63), control: pt(116, 60))
            p.addQuadCurve(to: pt(80, 44), control: pt(84, 60))
            p.closeSubpath()
            p.addPath(line(pt(92, 61), pt(92, 74)))
            p.addPath(line(pt(108, 61), pt(108, 74)))
            p.move(to: pt(74, 88))
            p.addQuadCurve(to: pt(100, 72), control: pt(86, 74))
            p.addQuadCurve(to: pt(126, 88), control: pt(114, 74))
        case .dou:
            p.move(to: pt(70, 152))
            p.addLine(to: pt(66, 90))
            p.addQuadCurve(to: pt(100, 73), control: pt(80, 74))
            p.addQuadCurve(to: pt(134, 90), control: pt(120, 74))
            p.addLine(to: pt(130, 152))
            p.closeSubpath()
            p.addPath(line(pt(76, 88), pt(124, 88)))                 // clavicle
            p.addPath(line(pt(100, 90), pt(100, 134)))               // sternum
            p.move(to: pt(72, 112))                                  // rib shelf
            p.addQuadCurve(to: pt(100, 122), control: pt(84, 122))
            p.addQuadCurve(to: pt(128, 112), control: pt(116, 122))
        case .tare:
            p.move(to: pt(72, 154))
            p.addLine(to: pt(76, 186))
            p.addQuadCurve(to: pt(100, 198), control: pt(88, 198))
            p.addQuadCurve(to: pt(124, 186), control: pt(112, 198))
            p.addLine(to: pt(128, 154))
            p.closeSubpath()
            p.addPath(line(pt(84, 158), pt(96, 192)))                // inguinal lines
            p.addPath(line(pt(116, 158), pt(104, 192)))
        case .koteL:
            p.addPath(arm(mirrored: false))
        case .koteR:
            p.addPath(arm(mirrored: true))
        case .sune:
            p.addPath(leg(hip: 74))
            p.addPath(leg(hip: 102))
        }
        return p
    }

    /// One bare arm: deltoid cap, biceps taper, elbow, forearm, wrist.
    private static func arm(mirrored: Bool) -> Path {
        var p = Path()
        p.move(to: pt(66, 78))
        p.addQuadCurve(to: pt(50, 126), control: pt(52, 96))
        p.addLine(to: pt(46, 184))
        p.addLine(to: pt(58, 186))
        p.addLine(to: pt(62, 128))
        p.addQuadCurve(to: pt(76, 82), control: pt(70, 100))
        p.closeSubpath()
        p.addPath(line(pt(50, 126), pt(62, 128)))                    // elbow crease
        if mirrored { p = p.applying(mirror) }
        return p
    }

    /// One bare leg from hip crease to ankle, with the knee actually present.
    private static func leg(hip x: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(x, 198))
        p.addLine(to: pt(x + 24, 198))
        p.addQuadCurve(to: pt(x + 22, 234), control: pt(x + 24, 218))
        p.addLine(to: pt(x + 20, 308))
        p.addLine(to: pt(x + 4, 308))
        p.addQuadCurve(to: pt(x + 2, 234), control: pt(x, 268))
        p.closeSubpath()
        p.addPath(line(pt(x + 2, 234), pt(x + 22, 234)))             // knee
        return p
    }

    private static let mirror = CGAffineTransform(translationX: 200, y: 0).scaledBy(x: -1, y: 1)

    static func path(_ slot: ArmourSlot, rank: Int, layer: ArtLayer) -> Path {
        guard rank >= 1, rank <= 4 else {
            return layer == .stroke ? silhouette(slot) : Path()
        }
        switch slot {
        case .men:   return helm(rank, layer)
        case .dou:   return cuirass(rank, layer)
        case .tare:  return tassets(rank, layer)
        case .koteL: return sleeve(rank, layer, mirrored: false)
        case .koteR: return sleeve(rank, layer, mirrored: true)
        case .sune:  return greaves(rank, layer)
        }
    }

    // MARK: helm — hood → lashed cap → bowl + kozane shikoro → plate + menpo + maedate

    /// Tier I. A closed, soft, slightly asymmetric hood that drapes onto the trapezius.
    /// Clockwise, so the tier-I fill can still be cut into if it ever needs to be.
    private static func hood() -> Path {
        var p = Path()
        p.move(to: pt(73, 56))
        p.addCurve(to: pt(100, 9), control1: pt(72, 26), control2: pt(83, 9))
        p.addCurve(to: pt(127, 56), control1: pt(117, 9), control2: pt(128, 26))
        p.addQuadCurve(to: pt(126, 74), control: pt(130, 68))
        p.addQuadCurve(to: pt(100, 82), control: pt(113, 80))
        p.addQuadCurve(to: pt(74, 74), control: pt(87, 80))
        p.addQuadCurve(to: pt(73, 56), control: pt(70, 68))
        p.closeSubpath()
        return p
    }

    /// Tiers II–IV. A hard bowl: `spread` half-width at the brow, `top` the crown height.
    private static func bowl(spread: CGFloat, top: CGFloat, base: CGFloat) -> Path {
        var p = Path()
        let drop = (base - top) * 0.44
        p.move(to: pt(100 - spread, base))
        p.addCurve(to: pt(100, top),
                   control1: pt(100 - spread, top + drop), control2: pt(100 - spread * 0.55, top))
        p.addCurve(to: pt(100 + spread, base),
                   control1: pt(100 + spread * 0.55, top), control2: pt(100 + spread, top + drop))
        p.addLine(to: pt(100 - spread, base))
        p.closeSubpath()
        return p
    }

    private static func helm(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        switch rank {
        case 1:
            if layer == .fill {
                p.addPath(hood())                                    // the cloth itself
            } else {
                p.addPath(hood())
                // drape folds: the cloth gathers where the cord pulls it in
                p.move(to: pt(82, 24)); p.addQuadCurve(to: pt(79, 62), control: pt(77, 42))
                p.move(to: pt(118, 24)); p.addQuadCurve(to: pt(121, 62), control: pt(123, 42))
                p.move(to: pt(88, 68)); p.addQuadCurve(to: pt(100, 74), control: pt(94, 74))
                p.addPath(stitchRun(pt(86, 20), pt(86, 50), stitches: 4))
                p.addPath(stitchRun(pt(114, 20), pt(114, 50), stitches: 4))
                p.addPath(stitchRun(pt(78, 34), pt(122, 34), stitches: 7))
                p.addPath(knot(at: pt(100, 56), span: 22))           // cord tie under the jaw
                p.addPath(fray(from: 76, to: 124, y: 80, depth: 4.5, teeth: 6))
            }
        case 2:
            let cap = poly([pt(72, 58), pt(72, 40), pt(78, 28), pt(100, 24), pt(122, 28),
                            pt(128, 40), pt(128, 58)])
            let band = CGRect(x: 70, y: 44, width: 60, height: 11)
            let cheekL = poly([pt(72, 56), pt(84, 56), pt(82, 78), pt(70, 72)])
            let cheekR = poly([pt(128, 56), pt(130, 72), pt(118, 78), pt(116, 56)])
            if layer == .fill {
                p.addPath(cap)
                p.addPath(groove(CGRect(x: 76, y: 38, width: 48, height: 1.8)))   // crown seam
                p.addPath(plate(band, chamfer: 3))
                p.addPath(rivetRow(from: 78, to: 122, y: 49.5, count: 6, radius: 1.9, sunk: true))
                p.addPath(cheekL); p.addPath(cheekR)
            } else {
                // the hood is STILL THERE underneath — that is what "reinforced" means
                p.addPath(hood())
                p.addPath(cap)
                p.addPath(plate(band, chamfer: 3))
                p.addPath(rivetRow(from: 78, to: 122, y: 49.5, count: 6, radius: 1.9, sunk: false))
                p.addPath(cheekL); p.addPath(cheekR)
                p.addPath(lashing(in: CGRect(x: 73, y: 58, width: 11, height: 18), crosses: 2))
                p.addPath(lashing(in: CGRect(x: 116, y: 58, width: 11, height: 18), crosses: 2))
                p.addPath(specular([pt(76, 54), pt(76, 40), pt(82, 31), pt(97, 27)]))
            }
        case 3:
            let shikoro = CGRect(x: 62, y: 54, width: 76, height: 30)
            let flare = poly([pt(70, 52), pt(130, 52), pt(142, 84), pt(58, 84)])
            if layer == .fill {
                p.addPath(bowl(spread: 30, top: 16, base: 54))
                p.addPath(groove(CGRect(x: 98.6, y: 16, width: 2.8, height: 36)))  // tehen ridge
                p.addPath(kozane(in: shikoro, rows: 4, cols: 9))
            } else {
                p.addPath(bowl(spread: 30, top: 16, base: 54))
                p.addPath(flare)
                p.addPath(line(pt(70, 52), pt(130, 52)))              // koshimaki rim
                p.addPath(odoshi(in: shikoro, columns: 4))
                p.addPath(line(pt(100, 13), pt(100, 52)))             // crown rib
                p.addPath(specular([pt(78, 50), pt(80, 28), pt(94, 16)]))
            }
        default:
            // the widest silhouette in the set: crest above, mask below, shikoro out to 54/146
            let menpo = poly([pt(78, 56), pt(122, 56), pt(118, 70), pt(110, 80),
                              pt(90, 80), pt(82, 70)])
            let shikoroL = poly([pt(70, 54), pt(70, 62), pt(58, 86), pt(54, 78)])
            let shikoroR = poly([pt(130, 54), pt(146, 78), pt(142, 86), pt(130, 62)])
            // kuwagata: two horns off a centre boss. A crest is the one thing on the whole
            // figure that exists for no reason except rank, which is exactly why it is here.
            var crest = poly([pt(93, 22), pt(84, 2), pt(90, 0), pt(98, 20)])
            crest.addPath(poly([pt(107, 22), pt(110, 0), pt(116, 2), pt(102, 20)]))
            if layer == .fill {
                p.addPath(bowl(spread: 30, top: 10, base: 56))
                p.addPath(groove(CGRect(x: 72, y: 44, width: 56, height: 2)))      // brow bevel
                p.addPath(rivetRow(from: 78, to: 122, y: 39, count: 5, radius: 2, sunk: true))
                p.addPath(menpo)
                p.addPath(groove(CGRect(x: 88, y: 68, width: 24, height: 2.2)))    // mouth slit
                p.addPath(groove(CGRect(x: 84, y: 60, width: 12, height: 1.8)))    // eye slots
                p.addPath(groove(CGRect(x: 104, y: 60, width: 12, height: 1.8)))
                p.addPath(shikoroL); p.addPath(shikoroR)
                p.addPath(lameGrooves(in: CGRect(x: 58, y: 62, width: 84, height: 22), count: 3))
                p.addPath(crest)
                p.addEllipse(in: CGRect(x: 94, y: 14, width: 12, height: 12))       // crest boss
                p.addPath(sink(pt(100, 20), 3))
            } else {
                p.addPath(bowl(spread: 30, top: 10, base: 56))
                p.addPath(line(pt(70, 56), pt(130, 56)))              // hachi rim
                p.addPath(line(pt(72, 45), pt(128, 45)))              // brow bevel, lit
                p.addPath(menpo)
                p.addPath(line(pt(88, 68), pt(112, 68)))
                p.addPath(shikoroL); p.addPath(shikoroR)
                // solid lames sweeping down each side of the neck — plate, not scale, and
                // stopping at the mask so the face stays the thing you look at
                for i in 0..<3 {
                    let y = 64 + CGFloat(i) * 7
                    let w = 22 + CGFloat(i) * 8
                    p.addPath(line(pt(100 - w, y), pt(86, y)))
                    p.addPath(line(pt(114, y), pt(100 + w, y)))
                }
                p.addPath(crest)
                p.addEllipse(in: CGRect(x: 94, y: 14, width: 12, height: 12))
                p.addPath(specular([pt(76, 52), pt(78, 26), pt(94, 13)]))
                p.addPath(specular([pt(82, 60), pt(80, 70)]))
            }
        }
        return p
    }

    // MARK: cuirass — gi → lashed panels → kozane dō → one piece of lacquer with sode

    /// A V-taper, not a box: widest across the lats at y≈96, narrowest at the waist.
    /// A rounded rectangle is the single fastest way to make armour look like packaging.
    private static func torso(_ inset: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(77 - inset, 152))
        p.addCurve(to: pt(64 - inset, 96),
                   control1: pt(74 - inset, 130), control2: pt(64 - inset, 116))
        p.addQuadCurve(to: pt(100, 73), control: pt(78 - inset, 73))
        p.addQuadCurve(to: pt(136 + inset, 96), control: pt(122 + inset, 73))
        p.addCurve(to: pt(123 + inset, 152),
                   control1: pt(136 + inset, 116), control2: pt(126 + inset, 130))
        p.closeSubpath()
        return p
    }

    private static func cuirass(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        switch rank {
        case 1:
            if layer == .fill {
                p.addPath(torso(0))
            } else {
                p.addPath(torso(0))
                // the gi crosses left over right and the lapels are soft, not a printed V
                p.move(to: pt(80, 76))
                p.addQuadCurve(to: pt(100, 118), control: pt(92, 96))
                p.addQuadCurve(to: pt(120, 76), control: pt(108, 96))
                p.move(to: pt(86, 78)); p.addQuadCurve(to: pt(100, 112), control: pt(95, 94))
                p.addPath(stitchRun(pt(74, 96), pt(74, 140), stitches: 5))    // side seam
                p.addPath(stitchRun(pt(126, 96), pt(126, 140), stitches: 5))
                p.addPath(stitchRun(pt(84, 86), pt(116, 86), stitches: 6))    // shoulder yoke
                // obi: a folded sash with a knot, which is what holds the whole thing shut
                p.addPath(rounded(CGRect(x: 74, y: 124, width: 52, height: 10), 2))
                p.addPath(knot(at: pt(100, 129), span: 24))
                p.addPath(fray(from: 77, to: 123, y: 152, depth: 4, teeth: 6))
            }
        case 2:
            let chest = CGRect(x: 74, y: 86, width: 52, height: 40)
            if layer == .fill {
                p.addPath(lames(in: chest, count: 3, thickness: 10))
                p.addPath(rivetRow(from: 80, to: 120, y: 91, count: 5, radius: 1.8, sunk: true))
                p.addPath(rivetRow(from: 80, to: 120, y: 104, count: 5, radius: 1.8, sunk: true))
                p.addPath(rivetRow(from: 80, to: 120, y: 117, count: 5, radius: 1.8, sunk: true))
                p.addPath(plate(CGRect(x: 68, y: 76, width: 22, height: 9), chamfer: 2.5))
                p.addPath(plate(CGRect(x: 110, y: 76, width: 22, height: 9), chamfer: 2.5))
            } else {
                p.addPath(torso(1))                                   // cloth still visible
                p.addPath(lames(in: chest, count: 3, thickness: 10))
                p.addPath(plate(CGRect(x: 68, y: 76, width: 22, height: 9), chamfer: 2.5))
                p.addPath(plate(CGRect(x: 110, y: 76, width: 22, height: 9), chamfer: 2.5))
                // lashed on at both flanks, and the lashing is the story
                p.addPath(lashing(in: CGRect(x: 66, y: 92, width: 8, height: 30), crosses: 2))
                p.addPath(lashing(in: CGRect(x: 126, y: 92, width: 8, height: 30), crosses: 2))
                p.addPath(rivetRow(from: 80, to: 120, y: 91, count: 5, radius: 1.8, sunk: false))
                p.addPath(rivetRow(from: 80, to: 120, y: 117, count: 5, radius: 1.8, sunk: false))
                p.addPath(rounded(CGRect(x: 74, y: 132, width: 52, height: 8), 2))  // belt
                p.addPath(specular([pt(78, 122), pt(70, 98), pt(84, 79)]))
            }
        case 3:
            let field = CGRect(x: 70, y: 88, width: 60, height: 52)
            if layer == .fill {
                p.addPath(kozane(in: field, rows: 7, cols: 7))
                p.addPath(plate(CGRect(x: 68, y: 78, width: 64, height: 9), chamfer: 3)) // muna-ita
                p.addPath(groove(CGRect(x: 72, y: 82, width: 56, height: 1.6)))
                // sode: the shoulders start to grow, and the silhouette changes with them
                p.addPath(kozane(in: CGRect(x: 50, y: 82, width: 22, height: 30), rows: 4, cols: 2))
                p.addPath(kozane(in: CGRect(x: 128, y: 82, width: 22, height: 30), rows: 4, cols: 2))
            } else {
                p.addPath(torso(3))
                p.addPath(plate(CGRect(x: 68, y: 78, width: 64, height: 9), chamfer: 3))
                p.addPath(odoshi(in: field, columns: 3))
                p.addPath(rounded(CGRect(x: 50, y: 82, width: 22, height: 30), 3))
                p.addPath(rounded(CGRect(x: 128, y: 82, width: 22, height: 30), 3))
                p.addPath(line(pt(70, 140), pt(130, 140)))            // koshi-ita
                p.addPath(specular([pt(76, 134), pt(68, 100), pt(80, 82)]))
            }
        default:
            let body = torso(4)
            let sodeL = poly([pt(46, 80), pt(70, 78), pt(72, 116), pt(48, 112)])
            let sodeR = poly([pt(130, 78), pt(154, 80), pt(152, 112), pt(128, 116)])
            if layer == .fill {
                p.addPath(body)
                p.addPath(lameGrooves(in: CGRect(x: 66, y: 84, width: 68, height: 68), count: 5))
                p.addPath(groove(CGRect(x: 99, y: 80, width: 2.4, height: 72)))    // centre seam
                p.addPath(rivetRow(from: 74, to: 126, y: 82, count: 7, radius: 2, sunk: true))
                p.addPath(sodeL); p.addPath(sodeR)
                p.addPath(lameGrooves(in: CGRect(x: 47, y: 79, width: 24, height: 36), count: 4))
                p.addPath(lameGrooves(in: CGRect(x: 129, y: 79, width: 24, height: 36), count: 4))
                p.addPath(plate(CGRect(x: 82, y: 70, width: 36, height: 8), chamfer: 3)) // watagami
            } else {
                p.addPath(body)
                p.addPath(line(pt(100, 80), pt(100, 152)))            // gold seam
                for i in 1..<5 {                                      // lit lip of each lame
                    let y = 84 + CGFloat(i) * 13.6
                    p.addPath(line(pt(69, y), pt(131, y)))
                }
                p.addPath(sodeL); p.addPath(sodeR)
                for i in 1..<4 {
                    let y = 79 + CGFloat(i) * 9
                    p.addPath(line(pt(48, y), pt(70, y)))
                    p.addPath(line(pt(130, y), pt(152, y)))
                }
                p.addPath(plate(CGRect(x: 82, y: 70, width: 36, height: 8), chamfer: 3))
                p.addPath(rivetRow(from: 74, to: 126, y: 82, count: 7, radius: 2, sunk: false))
                p.addPath(specular([pt(78, 140), pt(68, 100), pt(84, 76)]))
                p.addPath(specular([pt(50, 110), pt(48, 82), pt(66, 79)]))
            }
        }
        return p
    }

    // MARK: kusazuri — cloth panels → banded → laced scale → lacquered lames to the knee

    private static func panelRects(_ hem: CGFloat, flare: CGFloat, top: CGFloat = 154) -> [CGRect] {
        (0..<4).map { i in
            let k = CGFloat(i) - 1.5
            return CGRect(x: 67 + CGFloat(i) * 16.5 + flare * k * 0.5, y: top,
                          width: 15 + flare * 0.4, height: hem - top)
        }
    }

    private static func tassets(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        switch rank {
        case 1:
            let rects = panelRects(190, flare: 1)
            if layer == .fill {
                for r in rects {
                    // a soft panel: the hem swings, so no two bottoms sit at the same height
                    var s = Path()
                    s.move(to: pt(r.minX, r.minY))
                    s.addLine(to: pt(r.maxX, r.minY))
                    s.addQuadCurve(to: pt(r.maxX - 1, r.maxY - 2), control: pt(r.maxX + 2, r.midY))
                    s.addQuadCurve(to: pt(r.minX + 1, r.maxY + 2), control: pt(r.midX, r.maxY + 5))
                    s.addQuadCurve(to: pt(r.minX, r.minY), control: pt(r.minX - 2, r.midY))
                    s.closeSubpath()
                    p.addPath(s)
                }
            } else {
                for r in rects {
                    p.move(to: pt(r.minX, r.minY))
                    p.addQuadCurve(to: pt(r.minX + 1, r.maxY + 2), control: pt(r.minX - 2, r.midY))
                    p.move(to: pt(r.maxX, r.minY))
                    p.addQuadCurve(to: pt(r.maxX - 1, r.maxY - 2), control: pt(r.maxX + 2, r.midY))
                    p.addPath(stitchRun(pt(r.midX, r.minY + 6), pt(r.midX, r.maxY - 6), stitches: 4))
                    p.addPath(fray(from: r.minX, to: r.maxX, y: r.maxY, depth: 4, teeth: 3))
                }
                p.addPath(rounded(CGRect(x: 66, y: 148, width: 68, height: 8), 3))   // sash
                p.addPath(knot(at: pt(100, 152), span: 18))
            }
        case 2:
            let rects = panelRects(198, flare: 4)
            let belt = CGRect(x: 65, y: 148, width: 70, height: 10)
            if layer == .fill {
                p.addPath(plate(belt, chamfer: 3))
                p.addPath(rivetRow(from: 72, to: 128, y: 153, count: 7, radius: 1.8, sunk: true))
                for r in rects {
                    p.addPath(lames(in: r.insetBy(dx: 0, dy: 2), count: 2, thickness: 9))
                }
            } else {
                for r in rects {
                    p.addPath(rounded(r, 3))
                    p.addPath(lames(in: r.insetBy(dx: 0, dy: 2), count: 2, thickness: 9))
                    p.addPath(rivetRow(from: r.minX + 3, to: r.maxX - 3, y: r.midY,
                                       count: 2, radius: 1.6, sunk: false))
                }
                p.addPath(plate(belt, chamfer: 3))
                p.addPath(rivetRow(from: 72, to: 128, y: 153, count: 7, radius: 1.8, sunk: false))
            }
        case 3:
            let rects = panelRects(208, flare: 8)
            if layer == .fill {
                for r in rects { p.addPath(kozane(in: r.insetBy(dx: 0.6, dy: 1.5), rows: 6, cols: 2)) }
                p.addPath(plate(CGRect(x: 64, y: 146, width: 72, height: 9), chamfer: 3))
                p.addPath(groove(CGRect(x: 68, y: 150, width: 64, height: 1.6)))
            } else {
                for r in rects {
                    p.addPath(rounded(r, 2))
                }
                p.addPath(plate(CGRect(x: 64, y: 146, width: 72, height: 9), chamfer: 3))
                p.addPath(specular([pt(68, 200), pt(66, 158)]))
            }
        default:
            // five panels, not four, hung longer and flared wider: the silhouette changes
            let rects: [CGRect] = (0..<5).map { i in
                let k = CGFloat(i) - 2
                return CGRect(x: 71 + CGFloat(i) * 13.5 + k * 3.2, y: 152, width: 13, height: 66)
            }
            if layer == .fill {
                for r in rects {
                    p.addPath(poly([pt(r.minX, r.minY), pt(r.maxX, r.minY),
                                    pt(r.maxX + 1.5, r.maxY - 7), pt(r.midX, r.maxY),
                                    pt(r.minX - 1.5, r.maxY - 7)]))
                    p.addPath(lameGrooves(in: r.insetBy(dx: -1, dy: 0), count: 5))
                }
                p.addPath(plate(CGRect(x: 62, y: 144, width: 76, height: 11), chamfer: 4))
                p.addPath(rivetRow(from: 70, to: 130, y: 149.5, count: 7, radius: 2, sunk: true))
            } else {
                for r in rects {
                    p.addPath(poly([pt(r.minX, r.minY), pt(r.maxX, r.minY),
                                    pt(r.maxX + 1.5, r.maxY - 7), pt(r.midX, r.maxY),
                                    pt(r.minX - 1.5, r.maxY - 7)]))
                    for i in 1..<5 {
                        let y = r.minY + r.height * CGFloat(i) / 5
                        p.addPath(line(pt(r.minX - 0.4, y), pt(r.maxX + 0.4, y)))
                    }
                }
                p.addPath(plate(CGRect(x: 62, y: 144, width: 76, height: 11), chamfer: 4))
                p.addPath(rivetRow(from: 70, to: 130, y: 149.5, count: 7, radius: 2, sunk: false))
                p.addPath(specular([pt(64, 152), pt(66, 146), pt(134, 146)]))
            }
        }
        return p
    }

    // MARK: kote — sleeve → splints → scale → plate to the knuckle

    /// The garment is always wider than the limb inside it. Drawing tiers I–III as two open
    /// lines made a forged sleeve thinner than the bare arm, which read as the figure losing
    /// mass on being armoured — the exact opposite of the progression.
    private static func sleeveOutline(_ w: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(68, 76))
        p.addQuadCurve(to: pt(50 - w, 126), control: pt(52 - w, 96))
        p.addLine(to: pt(46 - w, 186))
        p.addLine(to: pt(60, 188))
        p.addLine(to: pt(64, 128))
        p.addQuadCurve(to: pt(78, 82), control: pt(72, 100))
        p.closeSubpath()
        return p
    }

    private static func sleeve(_ rank: Int, _ layer: ArtLayer, mirrored: Bool) -> Path {
        var p = Path()

        switch rank {
        case 1:
            let cloth = sleeveOutline(3)
            if layer == .fill {
                p.addPath(cloth)
            } else {
                p.addPath(cloth)
                // folds gather at the elbow and at the cuff, which is where cloth folds
                p.move(to: pt(49, 122)); p.addQuadCurve(to: pt(64, 130), control: pt(56, 132))
                p.move(to: pt(47, 140)); p.addQuadCurve(to: pt(62, 146), control: pt(54, 148))
                p.addPath(stitchRun(pt(52, 96), pt(48, 178), stitches: 7))
                p.addPath(knot(at: pt(54, 162), span: 9))
                p.addPath(fray(from: 43, to: 60, y: 187, depth: 4.5, teeth: 4))
            }
        case 2:
            let forearm = CGRect(x: 44, y: 128, width: 19, height: 54)
            if layer == .fill {
                for i in 0..<3 {
                    let x = forearm.minX + CGFloat(i) * 6.6
                    p.addPath(plate(CGRect(x: x, y: forearm.minY, width: 5.2,
                                           height: forearm.height), chamfer: 1.6))
                }
                p.addPath(plate(CGRect(x: 46, y: 100, width: 22, height: 12), chamfer: 3))  // upper
                p.addPath(rivetRow(from: 50, to: 64, y: 106, count: 3, radius: 1.8, sunk: true))
            } else {
                p.addPath(sleeveOutline(3))                            // cloth still visible
                for i in 0..<3 {
                    let x = forearm.minX + CGFloat(i) * 6.6
                    p.addPath(plate(CGRect(x: x, y: forearm.minY, width: 5.2,
                                           height: forearm.height), chamfer: 1.6))
                }
                p.addPath(plate(CGRect(x: 46, y: 100, width: 22, height: 12), chamfer: 3))
                p.addPath(lashing(in: CGRect(x: 43, y: 136, width: 21, height: 38), crosses: 2))
                p.addPath(specular([pt(48, 178), pt(46, 130), pt(52, 104)]))
            }
        case 3:
            let field = CGRect(x: 43, y: 118, width: 21, height: 66)
            if layer == .fill {
                p.addPath(kozane(in: field, rows: 8, cols: 2))
                p.addPath(kozane(in: CGRect(x: 45, y: 92, width: 24, height: 24), rows: 3, cols: 2))
            } else {
                p.addPath(sleeveOutline(4))
                p.addPath(odoshi(in: field, columns: 2))
                p.addPath(rounded(CGRect(x: 45, y: 92, width: 24, height: 24), 4))   // shoulder
                p.addPath(rounded(CGRect(x: 43, y: 112, width: 22, height: 8), 3))   // elbow rim
                p.addPath(specular([pt(46, 180), pt(45, 122)]))
            }
        default:
            let armPlate = sleeveOutline(5)
            let elbow = CGRect(x: 42, y: 100, width: 25, height: 20)
            let hand = CGRect(x: 38, y: 186, width: 20, height: 15)
            if layer == .fill {
                p.addPath(armPlate)
                p.addPath(groove(CGRect(x: 50, y: 128, width: 2, height: 54)))       // ridge shadow
                p.addPath(lameGrooves(in: CGRect(x: 44, y: 130, width: 18, height: 52), count: 4))
                p.addPath(plate(elbow, chamfer: 6))
                p.addPath(rivetRow(from: 46, to: 62, y: 110, count: 3, radius: 2, sunk: true))
                p.addPath(plate(hand, chamfer: 4))
                p.addPath(groove(CGRect(x: 40, y: 194, width: 16, height: 1.8)))     // knuckle line
            } else {
                p.addPath(armPlate)
                p.addPath(line(pt(52, 130), pt(50, 182)))                            // splint ridge
                for i in 1..<4 {
                    let y = 130 + CGFloat(i) * 13
                    p.addPath(line(pt(44, y), pt(62, y)))
                }
                p.addPath(plate(elbow, chamfer: 6))
                p.addPath(rivetRow(from: 46, to: 62, y: 110, count: 3, radius: 2, sunk: false))
                p.addPath(plate(hand, chamfer: 4))
                p.addPath(line(pt(40, 194), pt(56, 194)))
                p.addPath(specular([pt(46, 182), pt(45, 128), pt(50, 104)]))
            }
        }

        if mirrored { p = p.applying(mirror) }
        return p
    }

    // MARK: suneate — wraps → splints → scaled shin → gold-fitted plate

    /// The leg is drawn here, hip to ankle, at every tier — not just the shin. Before this,
    /// the figure had a 48-unit dead zone between the tasset hem and a pair of floating
    /// shins, which is what made the whole reward screen read as parts rather than a person.
    private static func greaves(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        let hips: [CGFloat] = [76, 100]
        func thigh(_ x: CGFloat) -> CGRect { CGRect(x: x + 3, y: 200, width: 18, height: 28) }
        func knee(_ x: CGFloat)  -> CGRect { CGRect(x: x + 2, y: 226, width: 20, height: 18) }
        func shin(_ x: CGFloat)  -> CGRect { CGRect(x: x + 3, y: 244, width: 18, height: 64) }

        switch rank {
        case 1:
            for x in hips {
                let s = shin(x)
                if layer == .fill {
                    // wrapped cloth as a soft mass, wider than the leg it covers and
                    // tapering into the ankle the way a bandage actually does
                    p.move(to: pt(s.minX - 3, s.minY + 4))
                    p.addQuadCurve(to: pt(s.midX, s.minY - 2), control: pt(s.midX - 6, s.minY - 2))
                    p.addQuadCurve(to: pt(s.maxX + 3, s.minY + 4), control: pt(s.midX + 6, s.minY - 2))
                    p.addLine(to: pt(s.maxX + 1, s.maxY + 1))
                    p.addLine(to: pt(s.minX - 1, s.maxY + 1))
                    p.closeSubpath()
                } else {
                    p.addPath(leg(hip: x))
                    // every turn overshoots the shin and the stagger alternates, so it reads
                    // as bandage rather than as rungs
                    for i in 0..<7 {
                        let y = s.minY + 3 + CGFloat(i) * (s.height - 6) / 6
                        let lean: CGFloat = i.isMultiple(of: 2) ? 5 : 2.5
                        p.move(to: pt(s.minX - 3.5, y + lean))
                        p.addQuadCurve(to: pt(s.maxX + 3.5, y), control: pt(s.midX, y + lean + 2))
                    }
                    p.addPath(knot(at: pt(s.midX, s.minY + 2), span: 10))
                    p.addPath(fray(from: s.minX - 2, to: s.maxX + 2, y: s.maxY + 1,
                                   depth: 4, teeth: 3))
                }
            }
        case 2:
            for x in hips {
                let s = shin(x)
                if layer == .fill {
                    for i in 0..<3 {
                        p.addPath(plate(CGRect(x: s.minX + 0.5 + CGFloat(i) * 6.2, y: s.minY,
                                               width: 5, height: s.height), chamfer: 1.6))
                    }
                    p.addPath(lames(in: thigh(x), count: 2, thickness: 9))
                    p.addPath(rivetRow(from: s.minX + 3, to: s.maxX - 3, y: s.minY + 4,
                                       count: 3, radius: 1.6, sunk: true))
                } else {
                    p.addPath(leg(hip: x))
                    for i in 0..<3 {
                        p.addPath(plate(CGRect(x: s.minX + 0.5 + CGFloat(i) * 6.2, y: s.minY,
                                               width: 5, height: s.height), chamfer: 1.6))
                    }
                    p.addPath(lashing(in: CGRect(x: s.minX - 2, y: s.minY + 8,
                                                 width: s.width + 4, height: s.height - 20),
                                      crosses: 2))
                    p.addPath(lames(in: thigh(x), count: 2, thickness: 9))
                    p.addPath(specular([pt(s.minX + 1, s.maxY - 6), pt(s.minX + 1, s.minY + 4)]))
                }
            }
        case 3:
            for x in hips {
                let s = shin(x)
                if layer == .fill {
                    p.addPath(kozane(in: s.insetBy(dx: 0.5, dy: 1), rows: 8, cols: 2))
                    p.addPath(kozane(in: thigh(x), rows: 3, cols: 2))         // haidate
                    p.addPath(plate(knee(x).insetBy(dx: 2, dy: 3), chamfer: 5))
                } else {
                    p.addPath(leg(hip: x))
                    p.addPath(rounded(s, 3))
                    p.addPath(rounded(thigh(x), 3))
                    p.addPath(plate(knee(x).insetBy(dx: 2, dy: 3), chamfer: 5))
                    p.addPath(specular([pt(s.minX + 1.5, s.maxY - 6), pt(s.minX + 1.5, s.minY + 3)]))
                }
            }
        default:
            for x in hips {
                let s = shin(x)
                // a tapered plate with an ankle flare — the tier-IV leg has a foot
                let shell = poly([pt(s.minX - 1.5, s.minY), pt(s.maxX + 1.5, s.minY),
                                  pt(s.maxX - 1, s.maxY - 6), pt(s.maxX + 1, s.maxY),
                                  pt(s.minX - 1, s.maxY), pt(s.minX + 1, s.maxY - 6)])
                if layer == .fill {
                    p.addPath(shell)
                    p.addPath(groove(CGRect(x: s.midX - 1, y: s.minY + 4,
                                            width: 2, height: s.height - 12)))
                    p.addPath(lameGrooves(in: s, count: 4))
                    p.addPath(plate(thigh(x).insetBy(dx: -2, dy: -2), chamfer: 4))
                    p.addPath(lameGrooves(in: thigh(x).insetBy(dx: -2, dy: -2), count: 3))
                    p.addPath(plate(knee(x), chamfer: 7))
                    p.addPath(rivetRow(from: knee(x).minX + 4, to: knee(x).maxX - 4,
                                       y: knee(x).midY, count: 3, radius: 1.8, sunk: true))
                } else {
                    p.addPath(shell)
                    p.addPath(line(pt(s.midX, s.minY + 5), pt(s.midX, s.maxY - 8)))
                    for i in 1..<4 {
                        let y = s.minY + s.height * CGFloat(i) / 4
                        p.addPath(line(pt(s.minX - 1, y), pt(s.maxX + 1, y)))
                    }
                    p.addPath(plate(thigh(x).insetBy(dx: -2, dy: -2), chamfer: 4))
                    p.addPath(plate(knee(x), chamfer: 7))
                    p.addPath(rivetRow(from: knee(x).minX + 4, to: knee(x).maxX - 4,
                                       y: knee(x).midY, count: 3, radius: 1.8, sunk: false))
                    p.addPath(specular([pt(s.minX, s.maxY - 8), pt(s.minX - 1, s.minY + 3),
                                        pt(s.midX, s.minY + 1)]))
                }
            }
        }
        return p
    }
}

// MARK: - shapes

/// One slot at one rank, one layer. `trim` on this is what draws the piece in.
struct ArmourPieceShape: Shape {
    let slot: ArmourSlot
    let rank: Int
    let layer: ArtLayer
    /// false = whole figure space; true = the slot crop, for icon wells.
    var cropped: Bool = false

    init(slot: ArmourSlot, rank: Int, layer: ArtLayer, cropped: Bool = false) {
        self.slot = slot
        self.rank = rank
        self.layer = layer
        self.cropped = cropped
    }

    /// The model speaks `Rarity`, not integers. This is the only bridge. Mythic draws the
    /// tier-IV plate: there is no fifth drawing, and there does not need to be.
    init(slot: ArmourSlot, rarity: Rarity, layer: ArtLayer, cropped: Bool = false) {
        self.init(slot: slot, rank: rarity.artTier, layer: layer, cropped: cropped)
    }

    /// Optical sizing. A cropped piece under `ArmourIconGrid.threshold` is drawn from the
    /// icon geometry instead — the figure's kozane lattice is sub-pixel in a 46 pt well and
    /// all four tiers collapse into the same smear. Above the threshold (the 168 pt reveal
    /// stage) the full figure art is used, because there the detail is the point.
    func path(in rect: CGRect) -> Path {
        if cropped, min(rect.width, rect.height) < ArmourIconGrid.threshold {
            return ArmourIconArt.path(slot, rank: rank, layer: layer)
                .applying(ArmourGrid.fit(ArmourIconGrid.box, into: rect))
        }
        let source = cropped ? ArmourGrid.crop(slot) : ArmourGrid.box
        return ArmourArt.path(slot, rank: rank, layer: layer)
            .applying(ArmourGrid.fit(source, into: rect))
    }
}

struct ArmourSilhouetteShape: Shape {
    let slot: ArmourSlot
    var cropped: Bool = false

    func path(in rect: CGRect) -> Path {
        if cropped, min(rect.width, rect.height) < ArmourIconGrid.threshold {
            return ArmourIconArt.silhouette(slot)
                .applying(ArmourGrid.fit(ArmourIconGrid.box, into: rect))
        }
        let source = cropped ? ArmourGrid.crop(slot) : ArmourGrid.box
        return ArmourArt.silhouette(slot).applying(ArmourGrid.fit(source, into: rect))
    }
}
