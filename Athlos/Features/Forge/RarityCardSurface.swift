//  RarityCardSurface.swift — Chassis · Features/Forge
//  The plate a loot card is printed on, and the one animated edge in the app.
//
//  Everything here is vector: two filled shapes, one stroked border, one stroked corner
//  path, and — at the two top tiers — a single `Canvas` stroke moving a specular highlight
//  around the rim. No blurred view stacks, no particles, no bitmaps. The whole surface is
//  four draw calls at Common and six at Legendary. Mythic adds the ember rim from
//  MythicTreatment: one rasterised glow whose opacity breathes.
//
//  Reduce Motion removes the sweep entirely and leaves the static border, which is the end
//  state. Nothing here ever blocks a tap: every layer is `allowsHitTesting(false)` or a
//  background.

import SwiftUI

// MARK: - Corner detail

/// Brackets tangent to the card edge, inset inside the border so the corner reads as a
/// doubled line rather than a thicker one. `fittings` adds the four kanamono studs.
struct RarityCornerMarks: Shape {
    let detail: RarityStyle.CornerDetail
    let length: CGFloat
    /// Far enough in that the mitre clears the 18pt continuous curve — the arc's closest
    /// approach on the diagonal is 5.3pt from the corner, so 8pt sits inside it with light
    /// to spare and the bracket reads as one L rather than two loose ticks.
    var inset: CGFloat = 8

    func path(in rect: CGRect) -> Path {
        var p = Path()
        guard detail != .none, length > 0 else { return p }

        let r = rect.insetBy(dx: inset, dy: inset)
        let len = min(length, min(r.width, r.height) / 2)
        guard len > 0 else { return p }

        for (leading, top) in Self.corners(detail) {
            let x = leading ? r.minX : r.maxX
            let y = top ? r.minY : r.maxY
            let dx: CGFloat = leading ? 1 : -1
            let dy: CGFloat = top ? 1 : -1
            p.move(to: CGPoint(x: x, y: y + dy * len))
            p.addLine(to: CGPoint(x: x, y: y))
            p.addLine(to: CGPoint(x: x + dx * len, y: y))
        }
        return p
    }

    /// (isLeading, isTop) per tier.
    static func corners(_ detail: RarityStyle.CornerDetail) -> [(Bool, Bool)] {
        switch detail {
        case .none:     return []
        case .diagonal: return [(true, true), (false, false)]
        case .all, .fittings:
            return [(true, true), (false, true), (true, false), (false, false)]
        }
    }
}

/// The kanamono studs, one at each bracket mitre. Filled, not stroked — a rivet reads as
/// mass, and mass is the whole difference between tier III and tier IV.
struct RarityCornerFittings: Shape {
    var inset: CGFloat = 8
    var size: CGFloat = 4.5

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = rect.insetBy(dx: inset, dy: inset)
        for (leading, top) in [(true, true), (false, true), (true, false), (false, false)] {
            let cx = leading ? r.minX : r.maxX
            let cy = top ? r.minY : r.maxY
            p.move(to: CGPoint(x: cx, y: cy - size))
            p.addLine(to: CGPoint(x: cx + size, y: cy))
            p.addLine(to: CGPoint(x: cx, y: cy + size))
            p.addLine(to: CGPoint(x: cx - size, y: cy))
            p.closeSubpath()
        }
        return p
    }
}

// MARK: - The animated edge (top tier only)

/// A specular highlight travelling once around the rim, then resting. The rest is the point:
/// a highlight that never stops is a slot machine, and this has to survive its tenth viewing.
/// 0.9s of travel every 3.6s, at 2pt, in the tier's own gold; Mythic runs it in gilt on the
/// shared `MythicClock` so it crosses the rim as the plate sweep crosses the art.
struct RarityEdgeSheen: View {
    var cornerRadius: CGFloat = Radius.loot
    var lineWidth: CGFloat = 2
    var colour: Color = CH.rarityLegendary
    var period: Double = 3.6
    var sweep: Double = 0.9

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                guard let t = phase(timeline.date), size.width > 1, size.height > 1 else { return }
                let inset = lineWidth / 2
                let rect = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
                let path = Path(roundedRect: rect,
                                cornerRadius: max(cornerRadius - inset, 1),
                                style: .continuous)
                let band = size.width * 0.5
                let travel = size.width + band * 2
                let x = -band + travel * t
                let shading = GraphicsContext.Shading.linearGradient(
                    Gradient(stops: [
                        .init(color: colour.opacity(0), location: 0),
                        .init(color: colour.opacity(0.85), location: 0.5),
                        .init(color: colour.opacity(0), location: 1)
                    ]),
                    startPoint: CGPoint(x: x, y: 0),
                    endPoint: CGPoint(x: x + band, y: size.height))
                context.stroke(path, with: shading, lineWidth: lineWidth)
            }
            .blendMode(.plusLighter)
        }
        .allowsHitTesting(false)
    }

    /// 0…1 while the highlight is travelling, `nil` while it rests. Eased at both ends so it
    /// arrives and leaves rather than snapping on.
    private func phase(_ date: Date) -> Double? {
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period)
        guard t < sweep else { return nil }
        let u = t / sweep
        return u * u * (3 - 2 * u)   // smoothstep
    }
}

// MARK: - The surface

struct RarityCardSurface: ViewModifier {
    let rarity: Rarity
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let s = RarityStyle.spec(rarity)
        let shape = RoundedRectangle(cornerRadius: Radius.loot, style: .continuous)

        content
            .background { shape.fill(s.plate) }
            .background { shape.fill(s.wash) }
            .overlay {
                if s.sheenOpacity > 0 {
                    shape.fill(RarityStyle.sheen(rarity))
                        .opacity(s.sheenOpacity)
                        .allowsHitTesting(false)
                }
            }
            .overlay { cornerLayer(s) }
            .overlay { shape.strokeBorder(borderStyle(s), lineWidth: s.strokeWidth) }
            .overlay {
                if s.living {
                    MythicEdgeGlow(cornerRadius: Radius.loot, lineWidth: s.strokeWidth)
                } else if s.animatedEdge && !reduceMotion {
                    RarityEdgeSheen(lineWidth: s.strokeWidth)
                }
            }
            .compositingGroup()
            .shadow(color: CH.rarity(rarity).opacity(s.glowOpacity), radius: s.glowRadius)
    }

    @ViewBuilder
    private func cornerLayer(_ s: RarityStyle.Spec) -> some View {
        let ink = rarity == .none ? CH.separator : CH.rarity(rarity)
        ZStack {
            RarityCornerMarks(detail: s.corner, length: s.cornerLength)
                .stroke(ink.opacity(0.85),
                        style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
            if s.corner == .fittings {
                RarityCornerFittings().fill(ink)
            }
        }
        .allowsHitTesting(false)
    }

    private func borderStyle(_ s: RarityStyle.Spec) -> AnyShapeStyle {
        switch rarity {
        case .none:      return AnyShapeStyle(CH.separator)
        case .legendary: return AnyShapeStyle(CH.legendarySheen)
        case .mythic:    return AnyShapeStyle(CH.mythicEmber)
        default:         return AnyShapeStyle(CH.rarity(rarity).opacity(s.strokeOpacity))
        }
    }
}

extension View {
    /// The Forge loot plate for a tier. Feature-local on purpose: the rarity grammar
    /// (corner detail, animated edge) is the Forge's, not the design system's.
    func rarityCardSurface(_ rarity: Rarity) -> some View {
        modifier(RarityCardSurface(rarity: rarity))
    }
}
