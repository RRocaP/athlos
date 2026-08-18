//  MythicTreatment.swift — Chassis · Features/Forge
//  What Mythic does that Legendary does not: it is alive.
//
//  There is no fifth-tier art. Mythic wears the tier-IV tōsei-gusoku — the gilt plate is
//  already the best thing in the catalogue — under one animated treatment, and the treatment
//  is the tier:
//
//    ember    the lacquer edges hold an ember that breathes, 4.4 s to a cycle;
//    sweep    once every 5.3 s a gilt highlight crosses the plate in 0.9 s, then nothing;
//    motes    a few dim sparks rise behind the figure, slowly, and are gone at the top.
//
//  Nothing here is random and nothing is loud: it has to look premium on the tenth viewing
//  and it has to stay cheap while he reads a number. One `TimelineView` per treated view at
//  30 fps drives three layers: a `Canvas` behind the art (one radial fill and at most nine
//  soft sparks), the art's own silhouette glow — a rasterised shadow whose *opacity* breathes,
//  so nothing is ever re-blurred — and a `Canvas` in front that draws nothing at all outside
//  the sweep window. Off screen it costs nothing at all (measured 0 % on another tab). Under
//  Reduce Motion the schedule is paused and every layer is its still end state: the ember at
//  rest-high, no sweep, no motes.
//
//  Colour is `CH.rarityMythic` and `CH.gilt` and nothing else.

import SwiftUI

// MARK: - The clock

/// Pure functions of wall time. Every Mythic surface on screen reads the same clock, so six
/// cards breathe together and the sweep crosses them as one — a rhythm, not six screensavers.
enum MythicClock {
    static let breathPeriod: TimeInterval = 4.4
    static let sweepPeriod:  TimeInterval = 5.3
    static let sweepLength:  TimeInterval = 0.9

    /// 0…1, sinusoidal. The ember is never out: callers map this onto a floor.
    static func breath(_ t: TimeInterval) -> Double {
        0.5 + 0.5 * sin(t / breathPeriod * 2 * .pi)
    }

    /// 0…1 while the highlight is crossing, `nil` the rest of the time. Smoothstepped so it
    /// arrives and leaves rather than snapping on.
    static func sweep(_ t: TimeInterval) -> Double? {
        let u = t.truncatingRemainder(dividingBy: sweepPeriod)
        guard u < sweepLength else { return nil }
        let p = u / sweepLength
        return p * p * (3 - 2 * p)
    }

    /// The instant Reduce Motion shows: breath at 0.75, no sweep in flight.
    static let still: TimeInterval = breathPeriod * (1 + 1.0 / 12)

    /// A deterministic 0…1 per (mote, channel). No RNG and no state: the same mote rises the
    /// same way on every launch.
    static func hash(_ i: Int, _ channel: Int) -> Double {
        let x = sin(Double(i * 7 + channel * 13 + 1) * 12.9898) * 43758.5453
        return x - x.rounded(.down)
    }

    /// The gilt band — 30% of the long side wide, leaning 20° off vertical — travelling from
    /// off the left edge to off the right at `progress`. Shared by the plate, the rim and the
    /// name so the one sweep crosses all three together.
    static func sweepShading(size: CGSize, progress: Double, peak: Double) -> GraphicsContext.Shading {
        let n = CGPoint(x: cos(0.35), y: sin(0.35))
        let band = max(size.width, size.height) * 0.30
        let extent = size.width * n.x + size.height * n.y
        let s0 = -band + (extent + 2 * band) * progress
        return .linearGradient(
            Gradient(stops: [
                .init(color: CH.gilt.opacity(0), location: 0),
                .init(color: CH.gilt.opacity(peak), location: 0.5),
                .init(color: CH.gilt.opacity(0), location: 1)
            ]),
            startPoint: CGPoint(x: n.x * s0, y: n.y * s0),
            endPoint: CGPoint(x: n.x * (s0 + band), y: n.y * (s0 + band)))
    }
}

// MARK: - The art, alive

/// The tier-IV bitmap under the living treatment. `image` is the render the slot (or the
/// whole figure) already owns; nothing new is drawn, only lit.
struct MythicLivingArt: View {
    let image: Image
    var mirrored: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            let t = reduceMotion ? MythicClock.still : timeline.date.timeIntervalSinceReferenceDate
            let breath = MythicClock.breath(t)
            GeometryReader { geo in
                let w = geo.size.width, h = geo.size.height
                let rim = min(14, max(3, min(w, h) * 0.05))
                ZStack {
                    // Behind: the floor light and the motes. Additive, so they warm the ground.
                    Canvas { ctx, size in
                        Self.drawFloor(&ctx, size: size, breath: breath)
                        if !reduceMotion { Self.drawMotes(&ctx, size: size, t: t) }
                    }
                    .blendMode(.plusLighter)

                    // The ember along the lacquer edges: the silhouette's own glow. Rasterised
                    // once, with room for the halo, and only its opacity moves.
                    art.frame(width: w, height: h)
                        .shadow(color: CH.rarityMythic.opacity(0.90), radius: rim)
                        .shadow(color: CH.rarityMythic.opacity(0.55), radius: rim * 2.6)
                        .frame(width: w + rim * 6, height: h + rim * 6)
                        .drawingGroup()
                        .opacity(0.35 + 0.65 * breath)

                    art.frame(width: w, height: h)

                    // In front: the gilt sweep, masked to the plate. Empty outside the window.
                    Canvas { ctx, size in
                        guard let p = MythicClock.sweep(t) else { return }
                        ctx.fill(Path(CGRect(origin: .zero, size: size)),
                                 with: MythicClock.sweepShading(size: size, progress: p, peak: 0.6))
                    }
                    .frame(width: w, height: h)
                    .mask { art.frame(width: w, height: h) }
                    .blendMode(.plusLighter)
                }
                .frame(width: w, height: h)
            }
        }
        .accessibilityHidden(true)
    }

    private var art: some View {
        image.resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .scaleEffect(x: mirrored ? -1 : 1, y: 1)
    }

    /// One radial fill, low and warm, centred a little below the middle — the forge light the
    /// piece stands in. It breathes with the rim.
    private static func drawFloor(_ ctx: inout GraphicsContext, size: CGSize, breath: Double) {
        let centre = CGPoint(x: size.width / 2, y: size.height * 0.56)
        let radius = max(size.width, size.height) * 0.5
        let colour = CH.rarityMythic.opacity(0.09 + 0.09 * breath)
        ctx.fill(Path(CGRect(origin: .zero, size: size)),
                 with: .radialGradient(Gradient(colors: [colour, CH.rarityMythic.opacity(0)]),
                                       center: centre, startRadius: 0, endRadius: radius))
    }

    /// Sparse, slow, dim. Three motes in a 76pt well, nine behind the full figure. Each has its
    /// own lane in the middle half of the frame, its own speed and phase; it fades in off the
    /// floor and is gone at the top. Drawn as a soft radial so it reads as a spark, not a dot.
    private static func drawMotes(_ ctx: inout GraphicsContext, size: CGSize, t: TimeInterval) {
        let side = min(size.width, size.height)
        let count = min(9, max(3, Int(size.width * size.height / 3600)))
        let scale = min(1.4, max(0.8, side / 150))
        for i in 0..<count {
            let rise = 6.5 + 3.5 * MythicClock.hash(i, 0)                     // seconds, floor → top
            let p = (t / rise + MythicClock.hash(i, 1)).truncatingRemainder(dividingBy: 1)
            let drift = sin(t / 3.1 + MythicClock.hash(i, 3) * 6.28) * side * 0.025
            let x = size.width * (0.26 + 0.48 * MythicClock.hash(i, 2)) + drift
            let y = size.height * (0.98 - 0.86 * p)
            let alpha = sin(p * .pi) * (0.30 + 0.30 * MythicClock.hash(i, 4))
            let r = (2.0 + 2.2 * MythicClock.hash(i, 5)) * scale
            let colour = MythicClock.hash(i, 6) < 0.6 ? CH.rarityMythic : CH.gilt
            let centre = CGPoint(x: x, y: y)
            ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)),
                     with: .radialGradient(Gradient(colors: [colour.opacity(alpha), colour.opacity(0)]),
                                           center: centre, startRadius: 0, endRadius: r))
        }
    }
}

// MARK: - The plate edge, alive

/// The Mythic plate edge: an ember glow just inside the rim that breathes, and the gilt
/// highlight travelling the rim once every 5.3 s. Laid over the static ember-gradient stroke.
struct MythicEdgeGlow: View {
    var cornerRadius: CGFloat = Radius.loot
    var lineWidth: CGFloat = 2
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                let t = reduceMotion ? MythicClock.still : timeline.date.timeIntervalSinceReferenceDate
                emberRim.opacity(0.25 + 0.50 * MythicClock.breath(t))
            }
            if !reduceMotion {
                RarityEdgeSheen(cornerRadius: cornerRadius, lineWidth: lineWidth,
                                colour: CH.gilt,
                                period: MythicClock.sweepPeriod, sweep: MythicClock.sweepLength)
            }
        }
        .allowsHitTesting(false)
    }

    /// Rasterised once, blur included, and clipped to the plate by that raster — so what stays
    /// is the inner half: the rim lit from within. Only its opacity moves.
    private var emberRim: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .strokeBorder(CH.rarityMythic, lineWidth: lineWidth + 2)
            .blur(radius: 6)
            .drawingGroup()
            .blendMode(.plusLighter)
    }
}

// MARK: - The name

/// The Mythic name: ember with the specular through it, and the same gilt sweep the plate
/// gets, on the same clock. Under Reduce Motion it is the still foil.
struct MythicFoilText: View {
    let text: String
    let font: Font
    let weight: Font.Weight
    let tracking: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        label
            .foregroundStyle(CH.mythicEmber)
            .overlay {
                if !reduceMotion {
                    TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                        Canvas { ctx, size in
                            let t = timeline.date.timeIntervalSinceReferenceDate
                            guard let p = MythicClock.sweep(t) else { return }
                            ctx.fill(Path(CGRect(origin: .zero, size: size)),
                                     with: MythicClock.sweepShading(size: size, progress: p, peak: 0.9))
                        }
                    }
                    .mask { label }
                    .blendMode(.plusLighter)
                    .allowsHitTesting(false)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
    }

    private var label: some View {
        Text(text).font(font).fontWeight(weight).tracking(tracking)
    }
}
