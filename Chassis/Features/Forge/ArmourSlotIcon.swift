//  ArmourSlotIcon.swift — Chassis · Features/Forge
//  The armour again, redrawn at icon size. Pure `Path`, no bitmaps, no SF Symbols.
//
//  Why a second set of paths exists at all: the figure art in `ArmourArt.swift` is authored
//  in a 200 × 320 space and is legible at 168–300 pt. Cropping a helm out of it into a 46 pt
//  well hands the renderer a nine-column kozane lattice inside 28 pt — sub-pixel cells, and
//  four tiers that mush into the same grey smear. This file is the optical-size counterpart:
//  the same four-tier grammar drawn with fewer, larger, heavier elements in a 44 × 44 box,
//  so the ladder still reads at a list-row icon.
//
//  The grammar is identical to the figure so the two never contradict each other:
//    I   cloth gi      soft closed body, drape folds, sashiko dashes, a cord knot, frayed hem.
//    II  reinforced    hard panels laid over that cloth, crossed lashing, a row of rivets.
//    III lamellar      kozane on odoshi lacing, and the silhouette widens.
//    IV  tōsei-gusoku  solid plate with shadow grooves, sode wings, menpo, maedate crest.
//
//  Depth is the same trick as the figure: reverse-wound sub-paths on the FILL layer punch
//  voids under the non-zero winding rule (grooves and rivet sinks read as inner shadow), and
//  the STROKE layer carries a specular contour along the top-left of every plate.
//
//  Minimum feature spacing is 3 units (≈ 3 pt in a 44 pt well) so a 1.5 pt stroke never
//  closes up. Nothing is drawn thinner than that.

import SwiftUI

// MARK: - the icon space

enum ArmourIconGrid {
    static let box = CGRect(x: 0, y: 0, width: 44, height: 44)

    /// Below this width the icon geometry is used instead of the figure crop. 96 pt sits
    /// well above the 46 pt list well and well below the 168 pt reveal stage.
    static let threshold: CGFloat = 96
}

// MARK: - primitives (file-local; deliberately not shared with the figure art)

private func ip(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func iRound(_ r: CGRect, _ c: CGFloat) -> Path { Path(roundedRect: r, cornerRadius: c) }

private func iLine(_ a: CGPoint, _ b: CGPoint) -> Path {
    var p = Path(); p.move(to: a); p.addLine(to: b); return p
}

/// Closed polygon in the order given. Author CLOCKWISE (y-down) so voids can cut into it.
private func iPoly(_ pts: [CGPoint]) -> Path {
    var p = Path()
    guard let first = pts.first else { return p }
    p.move(to: first)
    for q in pts.dropFirst() { p.addLine(to: q) }
    p.closeSubpath()
    return p
}

/// An open polyline — the specular edge, and any contour that must not close.
private func iOpen(_ pts: [CGPoint]) -> Path {
    var p = Path()
    guard let first = pts.first else { return p }
    p.move(to: first)
    for q in pts.dropFirst() { p.addLine(to: q) }
    return p
}

// MARK: voids — anticlockwise, so the non-zero rule reads them as shadow

private func iGroove(_ r: CGRect) -> Path {
    var p = Path()
    p.move(to: ip(r.minX, r.minY))
    p.addLine(to: ip(r.minX, r.maxY))
    p.addLine(to: ip(r.maxX, r.maxY))
    p.addLine(to: ip(r.maxX, r.minY))
    p.closeSubpath()
    return p
}

private func iSink(_ c: CGPoint, _ radius: CGFloat) -> Path {
    var p = Path()
    let k = radius * 0.7071
    let ring = [ip(c.x, c.y - radius), ip(c.x - k, c.y - k), ip(c.x - radius, c.y),
                ip(c.x - k, c.y + k), ip(c.x, c.y + radius), ip(c.x + k, c.y + k),
                ip(c.x + radius, c.y), ip(c.x + k, c.y - k)]
    p.move(to: ring[0])
    for q in ring.dropFirst() { p.addLine(to: q) }
    p.closeSubpath()
    return p
}

private func iRivets(from x0: CGFloat, to x1: CGFloat, y: CGFloat,
                     count: Int, radius: CGFloat = 1.3, sunk: Bool) -> Path {
    var p = Path()
    guard count > 0 else { return p }
    let step = count == 1 ? 0 : (x1 - x0) / CGFloat(count - 1)
    for i in 0..<count {
        let c = ip(count == 1 ? (x0 + x1) / 2 : x0 + step * CGFloat(i), y)
        if sunk { p.addPath(iSink(c, radius)) }
        else { p.addEllipse(in: CGRect(x: c.x - radius, y: c.y - radius,
                                       width: radius * 2, height: radius * 2)) }
    }
    return p
}

/// Horizontal shadow grooves between solid lames — tier IV's inner shadow.
private func iLameGrooves(in r: CGRect, count: Int, width: CGFloat = 1.1) -> Path {
    var p = Path()
    guard count > 1 else { return p }
    let step = r.height / CGFloat(count)
    for i in 1..<count {
        p.addPath(iGroove(CGRect(x: r.minX + 0.8, y: r.minY + step * CGFloat(i) - width / 2,
                                 width: r.width - 1.6, height: width)))
    }
    return p
}

// MARK: cloth — tier I only

private func iStitch(_ a: CGPoint, _ b: CGPoint, stitches: Int) -> Path {
    var p = Path()
    guard stitches > 0 else { return p }
    let dx = (b.x - a.x) / CGFloat(stitches * 2 - 1)
    let dy = (b.y - a.y) / CGFloat(stitches * 2 - 1)
    for i in 0..<stitches {
        let s = CGFloat(i * 2)
        p.addPath(iLine(ip(a.x + dx * s, a.y + dy * s),
                        ip(a.x + dx * (s + 1), a.y + dy * (s + 1))))
    }
    return p
}

private func iKnot(at c: CGPoint, span: CGFloat) -> Path {
    var p = Path()
    p.addPath(iLine(ip(c.x - span, c.y), ip(c.x - 1.7, c.y)))
    p.addPath(iLine(ip(c.x + 1.7, c.y), ip(c.x + span, c.y)))
    p.addEllipse(in: CGRect(x: c.x - 1.8, y: c.y - 1.5, width: 3.6, height: 3))
    p.addPath(iLine(ip(c.x - 1, c.y + 1.4), ip(c.x - 2.6, c.y + 5)))
    p.addPath(iLine(ip(c.x + 1, c.y + 1.4), ip(c.x + 2.4, c.y + 5)))
    return p
}

private func iFray(from x0: CGFloat, to x1: CGFloat, y: CGFloat, depth: CGFloat, teeth: Int) -> Path {
    var p = Path()
    guard teeth > 0, x1 > x0 else { return p }
    let step = (x1 - x0) / CGFloat(teeth)
    p.move(to: ip(x0, y))
    for i in 0..<teeth {
        p.addLine(to: ip(x0 + step * (CGFloat(i) + 0.5),
                         y + depth * (i.isMultiple(of: 2) ? 1 : 0.6)))
        p.addLine(to: ip(x0 + step * CGFloat(i + 1), y))
    }
    return p
}

// MARK: leather — tier II only

/// Crossed cord lashing: the one mark that says "a hard thing tied onto a soft thing".
private func iLash(in r: CGRect, crosses: Int) -> Path {
    var p = Path()
    guard crosses > 0, r.height > 0 else { return p }
    let step = r.height / CGFloat(crosses)
    for i in 0..<crosses {
        let y0 = r.minY + step * CGFloat(i) + 0.6
        let y1 = y0 + step - 1.2
        p.addPath(iLine(ip(r.minX, y0), ip(r.maxX, y1)))
        p.addPath(iLine(ip(r.maxX, y0), ip(r.minX, y1)))
    }
    return p
}

private func iLames(in r: CGRect, count: Int, thickness: CGFloat) -> Path {
    var p = Path()
    guard count > 0 else { return p }
    let step = r.height / CGFloat(count)
    for i in 0..<count {
        let y = r.minY + step * (CGFloat(i) + 0.5) - thickness / 2
        p.addPath(iRound(CGRect(x: r.minX, y: y, width: r.width, height: thickness),
                         thickness * 0.35))
    }
    return p
}

// MARK: scale — tier III only

/// Coarse kozane. Cells are never allowed below 3.2 units a side — past that the tier
/// stops being a texture and becomes noise.
private func iKozane(in r: CGRect, rows: Int, cols: Int) -> Path {
    var p = Path()
    guard rows > 0, cols > 0, r.width > 0, r.height > 0 else { return p }
    let cw = r.width / CGFloat(cols), ch = r.height / CGFloat(rows)
    guard cw >= 3.2, ch >= 3.2 else { return p }
    for row in 0..<rows {
        let offset = row.isMultiple(of: 2) ? 0 : cw / 2
        for col in 0..<cols {
            let x = r.minX + CGFloat(col) * cw + offset
            guard x + cw <= r.maxX + 0.4 else { continue }
            let cell = CGRect(x: x + 0.6, y: r.minY + CGFloat(row) * ch + 0.6,
                              width: cw - 1.2, height: ch - 1.2)
            guard cell.width > 0.6, cell.height > 0.6 else { continue }
            let f = min(cell.width, cell.height) * 0.42
            p.move(to: ip(cell.minX, cell.minY))
            p.addLine(to: ip(cell.maxX, cell.minY))
            p.addLine(to: ip(cell.maxX, cell.maxY - f))
            p.addQuadCurve(to: ip(cell.midX, cell.maxY), control: ip(cell.maxX, cell.maxY))
            p.addQuadCurve(to: ip(cell.minX, cell.maxY - f), control: ip(cell.minX, cell.maxY))
            p.closeSubpath()
        }
    }
    return p
}

/// The lit top lip of each scale row — one stroke per row, not per scale.
private func iLips(in r: CGRect, rows: Int) -> Path {
    var p = Path()
    guard rows > 0 else { return p }
    let ch = r.height / CGFloat(rows)
    for row in 0..<rows {
        let y = r.minY + ch * CGFloat(row) + 0.5
        p.addPath(iLine(ip(r.minX + 0.6, y), ip(r.maxX - 0.6, y)))
    }
    return p
}

private func iOdoshi(in r: CGRect, columns: Int) -> Path {
    var p = Path()
    guard columns > 1 else { return p }
    for i in 1..<columns {
        let x = r.minX + r.width * CGFloat(i) / CGFloat(columns)
        p.addPath(iLine(ip(x, r.minY + 0.6), ip(x, r.maxY - 0.6)))
    }
    return p
}

// MARK: plate — tier IV only

/// Chamfered, not rounded: lacquered iron does not radius.
private func iPlate(_ r: CGRect, chamfer c: CGFloat) -> Path {
    iPoly([ip(r.minX + c, r.minY), ip(r.maxX - c, r.minY), ip(r.maxX, r.minY + c),
           ip(r.maxX, r.maxY - c), ip(r.maxX - c, r.maxY), ip(r.minX + c, r.maxY),
           ip(r.minX, r.maxY - c), ip(r.minX, r.minY + c)])
}

// MARK: - the icons

enum ArmourIconArt {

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

    private static let iMirror = CGAffineTransform(translationX: 44, y: 0).scaledBy(x: -1, y: 1)

    // MARK: unforged — bare anatomy, never the tier-I garment in grey

    static func silhouette(_ slot: ArmourSlot) -> Path {
        var p = Path()
        switch slot {
        case .men:
            p.move(to: ip(13, 18))
            p.addCurve(to: ip(31, 18), control1: ip(13, 3), control2: ip(31, 3))
            p.addLine(to: ip(30, 24))
            p.addQuadCurve(to: ip(22, 32), control: ip(29, 31))
            p.addQuadCurve(to: ip(14, 24), control: ip(15, 31))
            p.closeSubpath()
            p.addPath(iLine(ip(18, 31), ip(18, 36)))        // neck
            p.addPath(iLine(ip(26, 31), ip(26, 36)))
            p.move(to: ip(9, 41))                            // trapezius
            p.addQuadCurve(to: ip(22, 35), control: ip(15, 36))
            p.addQuadCurve(to: ip(35, 41), control: ip(29, 36))
        case .dou:
            p.addPath(torsoOutline(0))
            p.addPath(iLine(ip(13, 13), ip(31, 13)))        // clavicle
            p.addPath(iLine(ip(22, 14), ip(22, 28)))        // sternum
        case .tare:
            p.addPath(iPoly([ip(10, 8), ip(34, 8), ip(31, 20), ip(13, 20)]))
            p.addPath(iPoly([ip(13, 20), ip(21, 20), ip(20, 40), ip(12, 40)]))
            p.addPath(iPoly([ip(23, 20), ip(31, 20), ip(32, 40), ip(24, 40)]))
        case .koteL, .koteR:
            p.addPath(iPoly([ip(17, 8), ip(30, 8), ip(26, 38), ip(13, 38)]))
            p.addPath(iLine(ip(16, 20), ip(28, 20)))        // forearm mid
        case .sune:
            p.addPath(iPoly([ip(10, 8), ip(19, 8), ip(18, 38), ip(11, 38)]))
            p.addPath(iPoly([ip(25, 8), ip(34, 8), ip(33, 38), ip(26, 38)]))
        }
        if slot == .koteR { p = p.applying(iMirror) }
        return p
    }

    // MARK: helm — hood → lashed cap → bowl + kozane shikoro → plate + menpo + crest

    /// Tier I: a closed, soft hood that drapes onto the shoulders. Clockwise.
    private static func hood() -> Path {
        var p = Path()
        p.move(to: ip(9, 25))
        p.addCurve(to: ip(22, 4), control1: ip(9, 11), control2: ip(14, 4))
        p.addCurve(to: ip(35, 25), control1: ip(30, 4), control2: ip(35, 11))
        p.addQuadCurve(to: ip(34, 33), control: ip(36, 30))
        p.addQuadCurve(to: ip(22, 37), control: ip(28, 36))
        p.addQuadCurve(to: ip(10, 33), control: ip(16, 36))
        p.addQuadCurve(to: ip(9, 25), control: ip(8, 30))
        p.closeSubpath()
        return p
    }

    private static func bowl(spread: CGFloat, top: CGFloat, base: CGFloat) -> Path {
        var p = Path()
        let drop = (base - top) * 0.44
        p.move(to: ip(22 - spread, base))
        p.addCurve(to: ip(22, top),
                   control1: ip(22 - spread, top + drop), control2: ip(22 - spread * 0.52, top))
        p.addCurve(to: ip(22 + spread, base),
                   control1: ip(22 + spread * 0.52, top), control2: ip(22 + spread, top + drop))
        p.addLine(to: ip(22 - spread, base))
        p.closeSubpath()
        return p
    }

    private static func helm(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        switch rank {
        case 1:
            if layer == .fill {
                p.addPath(hood())
            } else {
                p.addPath(hood())
                p.move(to: ip(14, 10)); p.addQuadCurve(to: ip(12, 28), control: ip(11, 19))
                p.move(to: ip(30, 10)); p.addQuadCurve(to: ip(32, 28), control: ip(33, 19))
                p.addPath(iStitch(ip(22, 6), ip(22, 20), stitches: 3))
                p.addPath(iKnot(at: ip(22, 26), span: 10))
                p.addPath(iFray(from: 11, to: 33, y: 36, depth: 3.4, teeth: 4))
            }
        case 2:
            let cap = iPoly([ip(8, 26), ip(8, 17), ip(12, 11), ip(22, 9), ip(32, 11),
                             ip(36, 17), ip(36, 26)])
            let band = CGRect(x: 7, y: 19, width: 30, height: 6)
            let cheekL = iPoly([ip(8, 25), ip(14, 25), ip(13, 36), ip(7, 33)])
            let cheekR = iPoly([ip(36, 25), ip(37, 33), ip(31, 36), ip(30, 25)])
            if layer == .fill {
                p.addPath(cap)
                p.addPath(iGroove(CGRect(x: 12, y: 15, width: 20, height: 1.1)))
                p.addPath(iPlate(band, chamfer: 2))
                p.addPath(iRivets(from: 11, to: 33, y: 22, count: 5, sunk: true))
                p.addPath(cheekL); p.addPath(cheekR)
            } else {
                p.addPath(hood())                             // the cloth is still there
                p.addPath(cap)
                p.addPath(iPlate(band, chamfer: 2))
                p.addPath(iRivets(from: 11, to: 33, y: 22, count: 5, sunk: false))
                p.addPath(cheekL); p.addPath(cheekR)
                p.addPath(iLash(in: CGRect(x: 8, y: 26, width: 6, height: 8), crosses: 1))
                p.addPath(iLash(in: CGRect(x: 30, y: 26, width: 6, height: 8), crosses: 1))
                p.addPath(iOpen([ip(10, 24), ip(10, 18), ip(14, 13), ip(21, 11)]))
            }
        case 3:
            let shikoro = CGRect(x: 5, y: 24, width: 34, height: 15)
            if layer == .fill {
                p.addPath(bowl(spread: 12, top: 4, base: 24))
                p.addPath(iGroove(CGRect(x: 21.4, y: 7, width: 1.2, height: 17)))   // tehen ridge
                p.addPath(iKozane(in: shikoro, rows: 2, cols: 5))
            } else {
                p.addPath(bowl(spread: 12, top: 4, base: 24))
                p.addPath(iPoly([ip(10, 23), ip(34, 23), ip(39, 39), ip(5, 39)]))   // shikoro flare
                p.addPath(iLine(ip(10, 23), ip(34, 23)))                            // koshimaki
                p.addPath(iLips(in: shikoro, rows: 2))
                p.addPath(iOdoshi(in: shikoro, columns: 5))
                p.addPath(iLine(ip(22, 5), ip(22, 23)))                             // crown rib
                p.addPath(iOpen([ip(12, 22), ip(13, 11), ip(19, 6)]))
            }
        default:
            let menpo = iPoly([ip(11, 22), ip(33, 22), ip(31, 30), ip(27, 36),
                               ip(17, 36), ip(13, 30)])
            let wingL = iPoly([ip(9, 21), ip(9, 25), ip(2, 37), ip(0, 32)])
            let wingR = iPoly([ip(35, 21), ip(44, 32), ip(42, 37), ip(35, 25)])
            let crest = iPoly([ip(15, 10), ip(18, 1), ip(22, 6), ip(26, 1), ip(29, 10), ip(22, 6)])
            if layer == .fill {
                p.addPath(bowl(spread: 13, top: 6, base: 22))
                p.addPath(iGroove(CGRect(x: 11, y: 17, width: 22, height: 1.2)))    // brow bevel
                p.addPath(iRivets(from: 14, to: 30, y: 14, count: 3, sunk: true))
                p.addPath(menpo)
                p.addPath(iGroove(CGRect(x: 16, y: 29, width: 12, height: 1.2)))    // mouth
                p.addPath(iGroove(CGRect(x: 14, y: 25, width: 6, height: 1.1)))     // eye slots
                p.addPath(iGroove(CGRect(x: 24, y: 25, width: 6, height: 1.1)))
                p.addPath(wingL); p.addPath(wingR)
                p.addPath(crest)
            } else {
                p.addPath(bowl(spread: 13, top: 6, base: 22))
                p.addPath(iLine(ip(9, 22), ip(35, 22)))                             // hachi rim
                p.addPath(iLine(ip(11, 18), ip(33, 18)))                            // brow, lit
                p.addPath(menpo)
                p.addPath(iLine(ip(16, 29), ip(28, 29)))
                p.addPath(wingL); p.addPath(wingR)
                for i in 0..<3 {                                                    // neck lames
                    let y = 25 + CGFloat(i) * 4
                    let w = 13 + CGFloat(i) * 4
                    p.addPath(iLine(ip(22 - w, y), ip(22 - 11, y)))
                    p.addPath(iLine(ip(22 + 11, y), ip(22 + w, y)))
                }
                p.addPath(crest)
                p.addPath(iLine(ip(22, 6), ip(22, 11)))
                p.addPath(iOpen([ip(11, 21), ip(12, 12), ip(19, 7)]))
            }
        }
        return p
    }

    // MARK: cuirass — gi → lashed panels → kozane dō → lacquer with sode

    private static func torsoOutline(_ inset: CGFloat) -> Path {
        var p = Path()
        p.move(to: ip(11 - inset, 40))
        p.addLine(to: ip(10 - inset, 14))
        p.addQuadCurve(to: ip(22, 6), control: ip(14 - inset, 5))
        p.addQuadCurve(to: ip(34 + inset, 14), control: ip(30 + inset, 5))
        p.addLine(to: ip(33 + inset, 40))
        p.closeSubpath()
        return p
    }

    private static func cuirass(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        switch rank {
        case 1:
            if layer == .fill {
                p.addPath(torsoOutline(0))
            } else {
                p.addPath(torsoOutline(0))
                p.move(to: ip(14, 9))                          // lapels, left over right
                p.addQuadCurve(to: ip(22, 24), control: ip(18, 15))
                p.addQuadCurve(to: ip(30, 9), control: ip(26, 15))
                p.move(to: ip(17, 10)); p.addQuadCurve(to: ip(22, 21), control: ip(20, 14))
                p.addPath(iStitch(ip(13, 16), ip(13, 34), stitches: 4))
                p.addPath(iStitch(ip(31, 16), ip(31, 34), stitches: 4))
                p.addPath(iRound(CGRect(x: 11, y: 28, width: 22, height: 4), 1.4))  // obi
                p.addPath(iKnot(at: ip(22, 30), span: 9))
                p.addPath(iFray(from: 11, to: 33, y: 40, depth: 3, teeth: 4))
            }
        case 2:
            let chest = CGRect(x: 12, y: 13, width: 20, height: 22)
            if layer == .fill {
                p.addPath(iLames(in: chest, count: 3, thickness: 5.6))
                p.addPath(iRivets(from: 15, to: 29, y: 16, count: 3, radius: 1.1, sunk: true))
                p.addPath(iRivets(from: 15, to: 29, y: 31, count: 3, radius: 1.1, sunk: true))
                p.addPath(iPlate(CGRect(x: 7, y: 8, width: 9, height: 4.5), chamfer: 1.4))
                p.addPath(iPlate(CGRect(x: 28, y: 8, width: 9, height: 4.5), chamfer: 1.4))
            } else {
                p.addPath(torsoOutline(0.5))                   // cloth still visible
                p.addPath(iLames(in: chest, count: 3, thickness: 5.6))
                p.addPath(iPlate(CGRect(x: 7, y: 8, width: 9, height: 4.5), chamfer: 1.4))
                p.addPath(iPlate(CGRect(x: 28, y: 8, width: 9, height: 4.5), chamfer: 1.4))
                p.addPath(iLash(in: CGRect(x: 8.5, y: 14, width: 4, height: 20), crosses: 2))
                p.addPath(iLash(in: CGRect(x: 31.5, y: 14, width: 4, height: 20), crosses: 2))
                p.addPath(iRivets(from: 15, to: 29, y: 16, count: 3, radius: 1.1, sunk: false))
                p.addPath(iOpen([ip(13, 33), ip(12, 15), ip(17, 9)]))
            }
        case 3:
            let field = CGRect(x: 11, y: 14, width: 22, height: 22)
            if layer == .fill {
                p.addPath(iKozane(in: field, rows: 4, cols: 4))
                p.addPath(iPlate(CGRect(x: 10, y: 9, width: 24, height: 4.5), chamfer: 1.6))
                p.addPath(iKozane(in: CGRect(x: 2, y: 11, width: 8, height: 14), rows: 3, cols: 1))
                p.addPath(iKozane(in: CGRect(x: 34, y: 11, width: 8, height: 14), rows: 3, cols: 1))
            } else {
                p.addPath(torsoOutline(1))
                p.addPath(iPlate(CGRect(x: 10, y: 9, width: 24, height: 4.5), chamfer: 1.6))
                p.addPath(iLips(in: field, rows: 4))
                p.addPath(iOdoshi(in: field, columns: 4))
                p.addPath(iRound(CGRect(x: 2, y: 11, width: 8, height: 14), 1.6))   // sode
                p.addPath(iRound(CGRect(x: 34, y: 11, width: 8, height: 14), 1.6))
                p.addPath(iLips(in: CGRect(x: 2, y: 11, width: 8, height: 14), rows: 3))
                p.addPath(iLips(in: CGRect(x: 34, y: 11, width: 8, height: 14), rows: 3))
                p.addPath(iOpen([ip(13, 34), ip(12, 15), ip(17, 9)]))
            }
        default:
            let body = torsoOutline(1.5)
            let sodeL = iPoly([ip(0, 10), ip(9, 9), ip(10, 27), ip(1, 25)])
            let sodeR = iPoly([ip(35, 9), ip(44, 10), ip(43, 25), ip(34, 27)])
            if layer == .fill {
                p.addPath(body)
                p.addPath(iLameGrooves(in: CGRect(x: 9, y: 12, width: 26, height: 28), count: 4))
                p.addPath(iGroove(CGRect(x: 21.4, y: 9, width: 1.2, height: 31)))   // centre seam
                p.addPath(iRivets(from: 13, to: 31, y: 11, count: 4, radius: 1.1, sunk: true))
                p.addPath(sodeL); p.addPath(sodeR)
                p.addPath(iLameGrooves(in: CGRect(x: 0, y: 9, width: 10, height: 18), count: 3))
                p.addPath(iLameGrooves(in: CGRect(x: 34, y: 9, width: 10, height: 18), count: 3))
            } else {
                p.addPath(body)
                p.addPath(iLine(ip(22, 8), ip(22, 40)))                             // gold seam
                for i in 1..<4 {
                    let y = 12 + CGFloat(i) * 7
                    p.addPath(iLine(ip(10, y), ip(34, y)))
                }
                p.addPath(sodeL); p.addPath(sodeR)
                for i in 1..<3 {
                    let y = 9 + CGFloat(i) * 6
                    p.addPath(iLine(ip(1, y), ip(9, y)))
                    p.addPath(iLine(ip(35, y), ip(43, y)))
                }
                p.addPath(iRivets(from: 13, to: 31, y: 11, count: 4, radius: 1.1, sunk: false))
                p.addPath(iOpen([ip(12, 36), ip(11, 15), ip(17, 8)]))
                p.addPath(iOpen([ip(2, 24), ip(1.5, 11), ip(8, 10)]))
            }
        }
        return p
    }

    // MARK: kusazuri — cloth panels → banded → laced scale → lacquered lames

    private static func panels(top: CGFloat, hem: CGFloat, flare: CGFloat) -> [CGRect] {
        (0..<4).map { i in
            let spread = flare * (CGFloat(i) - 1.5) / 1.5
            return CGRect(x: 4.5 + CGFloat(i) * 9 + spread, y: top, width: 7, height: hem - top)
        }
    }

    private static func tassets(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        switch rank {
        case 1:
            let rects = panels(top: 12, hem: 34, flare: 0.8)
            if layer == .fill {
                for r in rects {
                    var s = Path()
                    s.move(to: ip(r.minX, r.minY))
                    s.addLine(to: ip(r.maxX, r.minY))
                    s.addQuadCurve(to: ip(r.maxX - 0.6, r.maxY - 1), control: ip(r.maxX + 1, r.midY))
                    s.addQuadCurve(to: ip(r.minX + 0.6, r.maxY + 1), control: ip(r.midX, r.maxY + 2.5))
                    s.addQuadCurve(to: ip(r.minX, r.minY), control: ip(r.minX - 1, r.midY))
                    s.closeSubpath()
                    p.addPath(s)
                }
            } else {
                for r in rects {
                    p.move(to: ip(r.minX, r.minY))
                    p.addQuadCurve(to: ip(r.minX + 0.6, r.maxY + 1), control: ip(r.minX - 1, r.midY))
                    p.move(to: ip(r.maxX, r.minY))
                    p.addQuadCurve(to: ip(r.maxX - 0.6, r.maxY - 1), control: ip(r.maxX + 1, r.midY))
                    p.addPath(iFray(from: r.minX, to: r.maxX, y: r.maxY, depth: 2.6, teeth: 2))
                }
                p.addPath(iRound(CGRect(x: 3, y: 8, width: 38, height: 4), 1.4))
                p.addPath(iKnot(at: ip(22, 10), span: 8))
            }
        case 2:
            let rects = panels(top: 13, hem: 36, flare: 1.4)
            let belt = CGRect(x: 3, y: 7, width: 38, height: 5.5)
            if layer == .fill {
                p.addPath(iPlate(belt, chamfer: 2))
                p.addPath(iRivets(from: 8, to: 36, y: 9.7, count: 5, radius: 1.1, sunk: true))
                for r in rects { p.addPath(iLames(in: r.insetBy(dx: 0, dy: 1), count: 2, thickness: 5)) }
            } else {
                for r in rects {
                    p.addPath(iRound(r, 1.4))
                    p.addPath(iLames(in: r.insetBy(dx: 0, dy: 1), count: 2, thickness: 5))
                    p.addPath(iLash(in: CGRect(x: r.minX - 0.6, y: r.minY + 2,
                                               width: r.width + 1.2, height: r.height - 5),
                                    crosses: 1))
                }
                p.addPath(iPlate(belt, chamfer: 2))
                p.addPath(iRivets(from: 8, to: 36, y: 9.7, count: 5, radius: 1.1, sunk: false))
            }
        case 3:
            let rects = panels(top: 13, hem: 38, flare: 2.4)
            if layer == .fill {
                for r in rects { p.addPath(iKozane(in: r.insetBy(dx: 0.2, dy: 0.8), rows: 4, cols: 2)) }
                p.addPath(iPlate(CGRect(x: 3, y: 7, width: 38, height: 4.5), chamfer: 1.8))
                p.addPath(iGroove(CGRect(x: 6, y: 9, width: 32, height: 1)))
            } else {
                for r in rects {
                    p.addPath(iRound(r, 1.2))
                    p.addPath(iLips(in: r.insetBy(dx: 0.2, dy: 0.8), rows: 4))
                    p.addPath(iOdoshi(in: r, columns: 2))
                }
                p.addPath(iPlate(CGRect(x: 3, y: 7, width: 38, height: 4.5), chamfer: 1.8))
                p.addPath(iOpen([ip(6, 34), ip(5.5, 12)]))
            }
        default:
            // five lames-deep panels, hung longer and flared wider
            let rects: [CGRect] = (0..<5).map { i in
                let k = CGFloat(i) - 2
                return CGRect(x: 8 + CGFloat(i) * 6.4 + k * 1.4, y: 12, width: 5.6, height: 29)
            }
            if layer == .fill {
                for r in rects {
                    p.addPath(iPoly([ip(r.minX, r.minY), ip(r.maxX, r.minY),
                                     ip(r.maxX + 0.8, r.maxY - 3), ip(r.midX, r.maxY),
                                     ip(r.minX - 0.8, r.maxY - 3)]))
                    p.addPath(iLameGrooves(in: r, count: 4))
                }
                p.addPath(iPlate(CGRect(x: 2, y: 5, width: 40, height: 6), chamfer: 2.2))
                p.addPath(iRivets(from: 7, to: 37, y: 8, count: 5, radius: 1.2, sunk: true))
            } else {
                for r in rects {
                    p.addPath(iPoly([ip(r.minX, r.minY), ip(r.maxX, r.minY),
                                     ip(r.maxX + 0.8, r.maxY - 3), ip(r.midX, r.maxY),
                                     ip(r.minX - 0.8, r.maxY - 3)]))
                    for i in 1..<4 {
                        let y = r.minY + r.height * CGFloat(i) / 4
                        p.addPath(iLine(ip(r.minX - 0.3, y), ip(r.maxX + 0.3, y)))
                    }
                }
                p.addPath(iPlate(CGRect(x: 2, y: 5, width: 40, height: 6), chamfer: 2.2))
                p.addPath(iRivets(from: 7, to: 37, y: 8, count: 5, radius: 1.2, sunk: false))
                p.addPath(iOpen([ip(3, 10), ip(4, 6), ip(40, 6)]))
            }
        }
        return p
    }

    // MARK: kote — sleeve → splints → scale → plate to the knuckle

    /// At 46 pt the kote icon is a *bracer*, not a whole arm. Drawing shoulder-to-wrist in a
    /// 44-unit box produced a swooping horn shape that read as a boot; a forearm tube reads as
    /// armour immediately, and the mirror still separates left from right.
    private static func bracerOutline(_ w: CGFloat) -> Path {
        iPoly([ip(16 - w, 7), ip(31 + w, 7), ip(27 + w, 39), ip(12 - w, 39)])
    }

    private static func sleeve(_ rank: Int, _ layer: ArtLayer, mirrored: Bool) -> Path {
        var p = Path()
        let field = CGRect(x: 14, y: 11, width: 15, height: 24)

        switch rank {
        case 1:
            if layer == .fill {
                p.addPath(bracerOutline(1))                    // soft cloth body
            } else {
                p.addPath(bracerOutline(1))
                p.move(to: ip(14, 17)); p.addQuadCurve(to: ip(29, 19), control: ip(22, 21))
                p.move(to: ip(13, 29)); p.addQuadCurve(to: ip(28, 31), control: ip(21, 33))
                p.addPath(iStitch(ip(18, 9), ip(15, 36), stitches: 5))
                p.addPath(iKnot(at: ip(22, 24), span: 7))
                p.addPath(iFray(from: 11, to: 28, y: 39, depth: 3.2, teeth: 3))
            }
        case 2:
            if layer == .fill {
                for i in 0..<3 {
                    p.addPath(iPlate(CGRect(x: 14.5 + CGFloat(i) * 5, y: 11,
                                            width: 3.6, height: 24), chamfer: 1.2))
                }
                p.addPath(iPlate(CGRect(x: 14, y: 4, width: 16, height: 5), chamfer: 1.6))
                p.addPath(iRivets(from: 17, to: 27, y: 6.5, count: 3, radius: 1.1, sunk: true))
            } else {
                p.addPath(bracerOutline(1))                    // cloth still visible
                for i in 0..<3 {
                    p.addPath(iPlate(CGRect(x: 14.5 + CGFloat(i) * 5, y: 11,
                                            width: 3.6, height: 24), chamfer: 1.2))
                }
                p.addPath(iPlate(CGRect(x: 14, y: 4, width: 16, height: 5), chamfer: 1.6))
                p.addPath(iLash(in: CGRect(x: 13, y: 12, width: 17, height: 22), crosses: 3))
                p.addPath(iRivets(from: 17, to: 27, y: 6.5, count: 3, radius: 1.1, sunk: false))
                p.addPath(iOpen([ip(14, 35), ip(15.5, 12), ip(20, 6)]))
            }
        case 3:
            if layer == .fill {
                p.addPath(iKozane(in: field, rows: 5, cols: 2))
                p.addPath(iKozane(in: CGRect(x: 14, y: 2, width: 17, height: 8), rows: 2, cols: 2))
            } else {
                p.addPath(bracerOutline(0.5))
                p.addPath(iLips(in: field, rows: 5))
                p.addPath(iOdoshi(in: field, columns: 2))
                p.addPath(iRound(CGRect(x: 14, y: 2, width: 17, height: 8), 2))     // elbow rim
                p.addPath(iLips(in: CGRect(x: 14, y: 2, width: 17, height: 8), rows: 2))
                p.addPath(iOpen([ip(14, 34), ip(15, 12)]))
            }
        default:
            let hand = CGRect(x: 9, y: 35, width: 17, height: 8)
            if layer == .fill {
                p.addPath(bracerOutline(1.5))
                p.addPath(iGroove(CGRect(x: 21, y: 11, width: 1.2, height: 23)))     // ridge shadow
                p.addPath(iLameGrooves(in: CGRect(x: 13, y: 11, width: 17, height: 24), count: 4))
                p.addPath(iPlate(CGRect(x: 12, y: 2, width: 20, height: 8), chamfer: 3))
                p.addPath(iRivets(from: 17, to: 27, y: 6, count: 3, radius: 1.2, sunk: true))
                p.addPath(iPlate(hand, chamfer: 2.4))
                p.addPath(iGroove(CGRect(x: 11, y: 39, width: 13, height: 1.1)))
            } else {
                p.addPath(bracerOutline(1.5))
                p.addPath(iLine(ip(22, 11), ip(20, 34)))                             // splint ridge
                for i in 1..<4 {
                    let y = 11 + CGFloat(i) * 6
                    p.addPath(iLine(ip(13, y), ip(30, y)))
                }
                p.addPath(iPlate(CGRect(x: 12, y: 2, width: 20, height: 8), chamfer: 3))
                p.addPath(iRivets(from: 17, to: 27, y: 6, count: 3, radius: 1.2, sunk: false))
                p.addPath(iPlate(hand, chamfer: 2.4))
                p.addPath(iLine(ip(11, 39), ip(24, 39)))
                p.addPath(iOpen([ip(13, 34), ip(14.5, 11), ip(19, 4)]))
            }
        }

        if mirrored { p = p.applying(iMirror) }
        return p
    }

    // MARK: suneate — wraps → splints → scaled shin → gold-fitted plate

    private static func greaves(_ rank: Int, _ layer: ArtLayer) -> Path {
        var p = Path()
        let shins = [CGRect(x: 8, y: 14, width: 11, height: 25),
                     CGRect(x: 25, y: 14, width: 11, height: 25)]
        let knees = [CGRect(x: 8, y: 4, width: 11, height: 9),
                     CGRect(x: 25, y: 4, width: 11, height: 9)]

        switch rank {
        case 1:
            for s in shins {
                if layer == .fill {
                    p.addPath(iRound(s.insetBy(dx: -1.4, dy: -1), 4))     // soft wrapped mass
                } else {
                    for i in 0..<6 {
                        let y = s.minY + 2 + CGFloat(i) * (s.height - 4) / 5
                        let lean: CGFloat = i.isMultiple(of: 2) ? 2.4 : 1.2
                        p.move(to: ip(s.minX - 2, y + lean))
                        p.addQuadCurve(to: ip(s.maxX + 2, y), control: ip(s.midX, y + lean + 1.2))
                    }
                    p.addPath(iKnot(at: ip(s.midX, s.minY + 1), span: 5))
                    p.addPath(iFray(from: s.minX - 1, to: s.maxX + 1, y: s.maxY + 0.5,
                                    depth: 2.8, teeth: 2))
                }
            }
        case 2:
            for s in shins {
                if layer == .fill {
                    for i in 0..<2 {
                        p.addPath(iPlate(CGRect(x: s.minX + 1 + CGFloat(i) * 5, y: s.minY,
                                                width: 4, height: s.height), chamfer: 1.2))
                    }
                    p.addPath(iRivets(from: s.minX + 2.5, to: s.maxX - 2.5, y: s.minY + 2,
                                      count: 2, radius: 1, sunk: true))
                } else {
                    for i in 0..<2 {
                        p.addPath(iPlate(CGRect(x: s.minX + 1 + CGFloat(i) * 5, y: s.minY,
                                                width: 4, height: s.height), chamfer: 1.2))
                    }
                    p.addPath(iLash(in: CGRect(x: s.minX - 1, y: s.minY + 4,
                                               width: s.width + 2, height: s.height - 9),
                                    crosses: 3))
                    p.addPath(iOpen([ip(s.minX + 1, s.maxY - 3), ip(s.minX + 1, s.minY + 2)]))
                }
            }
        case 3:
            for (s, k) in zip(shins, knees) {
                if layer == .fill {
                    p.addPath(iKozane(in: s.insetBy(dx: 0.4, dy: 0.6), rows: 5, cols: 2))
                    p.addPath(iPlate(k.insetBy(dx: 1.4, dy: 1.6), chamfer: 2.4))
                } else {
                    p.addPath(iRound(s, 2))
                    p.addPath(iLips(in: s.insetBy(dx: 0.4, dy: 0.6), rows: 5))
                    p.addPath(iOdoshi(in: s, columns: 2))
                    p.addPath(iPlate(k.insetBy(dx: 1.4, dy: 1.6), chamfer: 2.4))
                    p.addPath(iOpen([ip(s.minX + 1, s.maxY - 2), ip(s.minX + 1, s.minY + 1)]))
                }
            }
        default:
            for (s, k) in zip(shins, knees) {
                let shell = iPoly([ip(s.minX - 1, s.minY), ip(s.maxX + 1, s.minY),
                                   ip(s.maxX - 0.6, s.maxY - 3), ip(s.maxX + 0.6, s.maxY),
                                   ip(s.minX - 0.6, s.maxY), ip(s.minX + 0.6, s.maxY - 3)])
                if layer == .fill {
                    p.addPath(shell)
                    p.addPath(iGroove(CGRect(x: s.midX - 0.6, y: s.minY + 2,
                                             width: 1.2, height: s.height - 6)))
                    p.addPath(iLameGrooves(in: s, count: 3))
                    p.addPath(iPlate(k, chamfer: 3))
                    p.addPath(iRivets(from: k.minX + 2.5, to: k.maxX - 2.5, y: k.midY,
                                      count: 2, radius: 1, sunk: true))
                } else {
                    p.addPath(shell)
                    p.addPath(iLine(ip(s.midX, s.minY + 2), ip(s.midX, s.maxY - 4)))
                    for i in 1..<3 {
                        let y = s.minY + s.height * CGFloat(i) / 3
                        p.addPath(iLine(ip(s.minX - 0.6, y), ip(s.maxX + 0.6, y)))
                    }
                    p.addPath(iPlate(k, chamfer: 3))
                    p.addPath(iRivets(from: k.minX + 2.5, to: k.maxX - 2.5, y: k.midY,
                                      count: 2, radius: 1, sunk: false))
                    p.addPath(iOpen([ip(s.minX - 0.4, s.maxY - 4), ip(s.minX - 0.8, s.minY + 1),
                                     ip(s.midX, s.minY)]))
                }
            }
        }
        return p
    }
}

// MARK: - shape

/// One slot at one rank, one layer, drawn at icon size. `ArmourPieceShape` routes to this
/// automatically below `ArmourIconGrid.threshold`, so callers do not have to choose.
struct ArmourSlotIconShape: Shape {
    let slot: ArmourSlot
    let rank: Int
    let layer: ArtLayer

    init(slot: ArmourSlot, rank: Int, layer: ArtLayer) {
        self.slot = slot
        self.rank = rank
        self.layer = layer
    }

    init(slot: ArmourSlot, rarity: Rarity, layer: ArtLayer) {
        self.init(slot: slot, rank: rarity.artTier, layer: layer)
    }

    func path(in rect: CGRect) -> Path {
        ArmourIconArt.path(slot, rank: rank, layer: layer)
            .applying(ArmourGrid.fit(ArmourIconGrid.box, into: rect))
    }
}
