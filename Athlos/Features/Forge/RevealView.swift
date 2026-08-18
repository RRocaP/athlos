//  RevealView.swift — Chassis · Features/Forge
//  The drop moment.
//
//  Staged like an ARPG drop and skippable at any point by a tap. It survives the tenth
//  viewing because the *content* differs every time — a different piece, a different tier, a
//  different real number — and because the staging is a ladder: Common is almost plain and
//  gets out of the way in ~0.7 s, Legendary earns the full ~1.15 s treatment, and Mythic
//  tops it at ~1.4 s: a longer, wider beam, a deeper impact with the three-beat haptic, and
//  the card arriving with its ember already breathing. Tier is not a recolour of the same
//  show; the show itself grows. That gradient is the progression.
//
//  Refused, deliberately: confetti, particles, screen shake, sound, slow motion. What is
//  borrowed from Diablo is the *drop* — the beam, the impact, the card assembling under it.
//  What is refused is the randomness. Every threshold here is a fixed published number,
//  visible long before it is hit, and every value on the card is read from the log.
//
//  Where it fires: never mid-session. The queue is pumped on the seal screen and on entering
//  the Forge. Logging a set can never trigger a full-screen takeover.
//
//  The choreography (times are Legendary; lower tiers compress the charge and drop stages):
//
//  | t (s) | stage                                                          |
//  |-------|----------------------------------------------------------------|
//  | 0.00  | ground dims, vertical rarity beam rises behind the landing spot |
//  | 0.25  | the piece draws in — stroke trim 0 → 1                          |
//  | 0.67  | it settles with an overshoot                                    |
//  | 0.71  | impact: full-frame lift, the glow blooms outward ONCE, haptic   |
//  | 0.79  | the name, then the japanese term, then the rarity word           |
//  | 0.97  | the earned stats stagger in                                     |
//  | 1.10  | one shimmer sweep across the card, and then it stops             |
//
//  Mythic is the one card that never goes still: the plate keeps its ember rim and the gilt
//  sweep every 5.3 s (MythicTreatment), because at that tier the movement *is* the tier.
//
//  Reduce Motion and inspect-an-owned-piece both skip straight to the end composition.

import SwiftUI

struct RevealView: View {
    let content: RevealCardContent
    let ranks: [ArmourSlot: Rarity]
    var isInspect: Bool = false
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Stage 1 — ground and beam
    @State private var dimIn = false
    @State private var beamRise: CGFloat = 0
    @State private var beamOn = false
    @State private var beamSpent = false

    // Stage 2 — the piece
    @State private var cardIn = false
    @State private var draw: CGFloat = 0
    @State private var fillIn = false
    @State private var pieceSettled = false

    // Stage 3 — impact
    @State private var lift = false
    @State private var bloom = false
    @State private var bloomArmed = false
    @State private var flash = false

    // Stage 4 — the card assembling
    @State private var nameIn = false
    @State private var glossIn = false
    @State private var rarityStep = 0
    @State private var rarityIn = false
    @State private var rarityPop = false
    @State private var affixCount = 0
    @State private var settled = false

    // Stage 5 — the one sweep
    @State private var shimmerPhase: CGFloat = 0

    @State private var finished = false
    @State private var started = false
    @State private var sequence: Task<Void, Never>?

    private var stagingPlan: Staging { Staging.for(content.rarity) }

    /// The rarity word ticks up through the tiers *below* the earned one and then lands on
    /// the real one. Common has nothing below it, so it simply states itself.
    private var ladder: [String] {
        let target = max(1, content.rarity.rawValue)
        let start = max(1, target - (stagingPlan.ladderDepth))
        return (start...target).compactMap { Rarity(rawValue: $0)?.lootLabel }
    }

    var body: some View {
        let plan = stagingPlan
        return GeometryReader { geo in
            ZStack {
                CH.bgBase.ignoresSafeArea()

                // 1 — ground dim. The screen falls away before anything arrives.
                Color.black
                    .opacity(dimIn ? plan.dim : 0)
                    .ignoresSafeArea()

                // 1 — the beam, behind where the piece lands.
                BeamColumn(colour: CH.rarity(content.rarity),
                           width: plan.beamWidth,
                           flanks: plan.flanks)
                    .frame(width: max(plan.beamWidth * 5, 200),
                           height: geo.size.height * plan.beamLength)
                    .scaleEffect(x: 1, y: beamRise, anchor: .center)
                    .opacity(beamOn ? (beamSpent ? plan.beamPeak * 0.28 : plan.beamPeak) : 0)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.36)
                    .blendMode(.plusLighter)
                    .allowsHitTesting(false)

                ForgeMaterial.aura(content.rarity)
                    .ignoresSafeArea()
                    .opacity(fillIn ? 1 : 0)
                    .allowsHitTesting(false)

                ScrollView {
                    card
                        .padding(.horizontal, Space.xl)
                        .padding(.vertical, Space.xxl)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scaleEffect(cardIn ? (lift ? plan.lift : (settled ? 1 : 1.01)) : 0.94)
                .opacity(cardIn ? 1 : 0)

                // 3 — the impact frame: one bloom outward, one flash, then gone. The ring
                // exists only for the ~0.6 s it is expanding: left mounted it would sit
                // behind the settled card as a halo.
                if plan.bloom, bloomArmed {
                    Circle()
                        .strokeBorder(CH.rarity(content.rarity).opacity(bloom ? 0 : 0.55),
                                      lineWidth: plan.bloomWidth)
                        .frame(width: 150, height: 150)
                        .blur(radius: 6)
                        .scaleEffect(bloom ? 3.4 : 0.35)
                        .position(x: geo.size.width / 2, y: geo.size.height * 0.36)
                        .blendMode(.plusLighter)
                        .allowsHitTesting(false)
                }
                if plan.flash > 0 {
                    CH.rarity(content.rarity)
                        .opacity(flash ? plan.flash : 0)
                        .ignoresSafeArea()
                        .blendMode(.plusLighter)
                        .allowsHitTesting(false)
                }
            }
            .compositingGroup()
        }
        .background(CH.bgBase.ignoresSafeArea())
        .contentShape(Rectangle())
        .onTapGesture { finished ? onClose() : finish() }
        .overlay(alignment: .topTrailing) { closeButton }
        .task { start() }
        .onDisappear { sequence?.cancel() }
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, onClose)
    }

    // MARK: The card

    private var card: some View {
        VStack(spacing: 0) {
            Text(content.eyebrow)
                .chassisLabelCapsStyle()
                .foregroundStyle(CH.textSecondary)
                .padding(.bottom, Space.l)

            stage
                .frame(height: 168)
                .padding(.bottom, Space.l)

            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Group {
                    if content.rarity == .mythic {
                        MythicFoilText(text: content.name, font: .chassisTitleRounded,
                                       weight: .bold, tracking: -0.4)
                    } else {
                        Text(content.name)
                            .chassisTitleRoundedStyle()
                            .foregroundStyle(CH.textPrimary)
                    }
                }
                .offset(y: nameIn ? 0 : 10)
                .opacity(nameIn ? 1 : 0)
                if !content.gloss.isEmpty {
                    Text(content.gloss)
                        .font(.chassisCallout)
                        .foregroundStyle(CH.textTertiary)
                        .offset(y: glossIn ? 0 : 8)
                        .opacity(glossIn ? 1 : 0)
                }
            }

            rarityWord.padding(.top, Space.xs)

            headline.padding(.top, Space.l)

            VStack(spacing: 0) {
                ForEach(Array(content.affixes.enumerated()), id: \.offset) { i, affix in
                    affixRow(affix, shown: i < affixCount)
                }
            }
            .padding(.top, Space.l)

            if !content.flavour.isEmpty {
                Text(content.flavour)
                    .font(.chassisCallout)
                    .foregroundStyle(CH.textTertiary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Space.l)
                    .opacity(settled ? 1 : 0)
            }
        }
        .padding(Space.xl)
        .frame(maxWidth: .infinity)
        .chassisLootSurface(content.rarity)
        .overlay {
            // Mythic arrives already alive: the ember rim breathes from the first frame the
            // card is on screen, under the beam, before the piece has even drawn.
            if content.rarity == .mythic { MythicEdgeGlow(cornerRadius: Radius.loot) }
        }
        .overlay { shimmer }
    }

    /// 5 — a single sweep of light across the assembled card. It runs once and stops; there
    /// is no loop, because a looping shimmer is a screensaver.
    @ViewBuilder private var shimmer: some View {
        if stagingPlan.shimmer {
            GeometryReader { geo in
                let band = geo.size.width * 0.34
                let travel = geo.size.width + band * 2
                LinearGradient(stops: [
                    .init(color: .white.opacity(0), location: 0),
                    .init(color: .white.opacity(0.22), location: 0.5),
                    .init(color: .white.opacity(0), location: 1)
                ], startPoint: .topLeading, endPoint: .bottomTrailing)
                .frame(width: band)
                .rotationEffect(.degrees(14))
                .offset(x: -band + travel * shimmerPhase)
                .opacity(shimmerPhase > 0 && shimmerPhase < 1 ? 1 : 0)
            }
            .mask(RoundedRectangle(cornerRadius: Radius.loot, style: .continuous))
            .blendMode(.plusLighter)
            .allowsHitTesting(false)
        }
    }

    private var stage: some View {
        ZStack {
            // The vector draws itself in (the strike); once settled, the forged render fades
            // over it. Line art can animate a draw-in, a bitmap cannot — so both earn a place.
            if let slot = content.slot {
                ArmourFigureView(ranks: ranks, only: slot, strokeWidth: 2.1, drawProgress: draw)
                    .opacity(pieceSettled ? 0 : 1)
                ArmourHeroView(slot: slot, rarity: ranks[slot] ?? .none)
                    .opacity(pieceSettled ? 1 : 0)
            } else {
                ArmourFigureView(ranks: ranks, strokeWidth: 1.8, drawProgress: draw)
            }
        }
        .animation(.easeOut(duration: 0.45), value: pieceSettled)
        // 2 — it does not just appear at rest: it overshoots, then settles onto the mark.
        .scaleEffect(pieceSettled ? 1 : (draw > 0.4 ? 1.06 : 0.98))
        .offset(y: fillIn ? 0 : 6)
    }

    private var rarityWord: some View {
        let index = min(rarityStep, max(ladder.count - 1, 0))
        let word = ladder.indices.contains(index) ? ladder[index] : ""
        let isFinal = rarityStep >= ladder.count - 1
        return Text(word)
            .chassisLabelCapsStyle()
            .foregroundStyle(!isFinal ? AnyShapeStyle(CH.textTertiary)
                             : content.rarity == .mythic ? AnyShapeStyle(CH.mythicEmber)
                             : AnyShapeStyle(CH.rarity(content.rarity)))
            .scaleEffect(rarityPop ? 1.08 : 1)
            .opacity(rarityIn ? 1 : 0)
            .animation(.easeOut(duration: 0.10), value: rarityPop)
            .accessibilityLabel(content.rarityLine)
    }

    private var headline: some View {
        VStack(spacing: Space.xxs) {
            Text(content.headline)
                .font(.chassisStat)
                .foregroundStyle(CH.textPrimary)
            Text(content.unit)
                .chassisLabelStyle()
                .foregroundStyle(CH.textTertiary)
                .multilineTextAlignment(.center)
        }
        .opacity(rarityIn ? 1 : 0)
    }

    private func affixRow(_ affix: ArmourStanding.Affix, shown: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.m) {
            Text(affix.value)
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textPrimary)
            Spacer(minLength: Space.m)
            Text(affix.label)
                .font(.chassisCaption)
                .foregroundStyle(CH.textSecondary)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, Space.s)
        .overlay(alignment: .top) {
            Rectangle().fill(CH.separator).frame(height: Metrics.hairline)
        }
        .opacity(shown ? 1 : 0)
        .offset(y: shown ? 0 : 6)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: 15, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(CH.textSecondary)
                .frame(width: Metrics.hitTarget, height: Metrics.hitTarget)
                .contentShape(Rectangle())
        }
        .padding(.trailing, Space.s)
        .accessibilityLabel("Close")
    }

    // MARK: The sequence

    private func start() {
        guard !started else { return }
        started = true
        ForgeHaptics.arm()

        // Inspecting an already-owned piece is not a drop, and Reduce Motion means the drop
        // degrades to its resolved state rather than a slower version of itself.
        guard !isInspect, !reduceMotion else {
            finish()
            return
        }

        let plan = stagingPlan

        sequence = Task { @MainActor in
            // 1 — ground dim + beam.
            withAnimation(.easeOut(duration: 0.18)) { dimIn = true; cardIn = true }
            beamOn = true
            withAnimation(.easeOut(duration: plan.beamRiseTime)) { beamRise = 1 }

            guard await hold(plan.charge) else { return }

            // 2 — the piece draws in.
            if plan.strikeTick { ForgeHaptics.strike() }
            withAnimation(.easeInOut(duration: plan.drawTime)) { draw = 1; fillIn = true }

            guard await hold(plan.drawTime) else { return }

            // 2 — settle, with the overshoot resolving onto the mark.
            withAnimation(.spring(response: 0.26, dampingFraction: 0.62)) { pieceSettled = true }

            guard await hold(0.04) else { return }

            // 3 — the impact frame. One lift, one bloom, one haptic.
            impact(plan)

            guard await hold(0.08) else { return }

            // 4 — the card assembles under it.
            withAnimation(.spring(response: 0.32, dampingFraction: 0.80)) { nameIn = true }
            guard await hold(0.06) else { return }
            withAnimation(.easeOut(duration: 0.20)) { glossIn = true }

            guard await hold(0.06) else { return }
            rarityIn = true
            for step in ladder.indices {
                guard !Task.isCancelled else { return }
                rarityStep = step
                if step < ladder.count - 1 {
                    guard await hold(0.07) else { return }
                }
            }
            rarityPop = true
            guard await hold(0.09) else { return }
            rarityPop = false

            for i in content.affixes.indices {
                guard !Task.isCancelled else { return }
                withAnimation(.easeOut(duration: 0.18)) { affixCount = i + 1 }
                guard await hold(0.045) else { return }
            }

            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) { settled = true }

            // 5 — one sweep, and then it is a still card forever.
            if plan.shimmer {
                withAnimation(.easeInOut(duration: 0.62)) { shimmerPhase = 1 }
            }
            finished = true
        }
    }

    /// The impact frame: a brief full-frame lift, the rarity glow blooming outward once, and
    /// the haptic scaled to the tier. Common gets a tick; Legendary gets the two-beat; Mythic
    /// gets the three-beat drop, the only one in the app.
    private func impact(_ plan: Staging) {
        switch content.rarity {
        case .none, .common: ChassisHaptics.setLogged()
        case .rare:          ChassisHaptics.setLogged()
        case .epic:          ChassisHaptics.sealed()
        case .legendary:     ChassisHaptics.rankUp()
        case .mythic:        ChassisHaptics.mythicDrop()
        }

        withAnimation(.easeOut(duration: 0.09)) { lift = true; flash = true }
        if plan.bloom {
            bloomArmed = true
            withAnimation(.easeOut(duration: 0.52)) { bloom = true }
        }
        // The beam has done its job the moment the piece lands: it dims to a residue rather
        // than hanging around competing with the card.
        withAnimation(.easeInOut(duration: 0.45)) { beamSpent = true }

        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 90_000_000)
            guard !Task.isCancelled, !finished else { return }
            withAnimation(.spring(response: 0.30, dampingFraction: 0.70)) { lift = false }
            withAnimation(.easeOut(duration: 0.22)) { flash = false }
            try? await Task.sleep(nanoseconds: 480_000_000)
            guard !Task.isCancelled else { return }
            bloomArmed = false
        }
    }

    /// Sleep, reporting whether the sequence is still alive.
    private func hold(_ seconds: Double) async -> Bool {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
        return !Task.isCancelled
    }

    /// Skip. Jumps straight to the resolved composition — it never fast-forwards the
    /// animation, and it never fires a haptic a second time.
    private func finish() {
        started = true
        sequence?.cancel()
        sequence = nil
        dimIn = true
        beamOn = false
        beamRise = 1
        beamSpent = true
        cardIn = true
        draw = 1
        fillIn = true
        pieceSettled = true
        lift = false
        bloom = false
        bloomArmed = false
        flash = false
        nameIn = true
        glossIn = true
        rarityIn = true
        rarityStep = max(0, ladder.count - 1)
        affixCount = content.affixes.count
        shimmerPhase = 1
        settled = true
        finished = true
    }
}

// MARK: - Staging

/// How much show a tier has earned. Higher rarities get *more staging*, not a repaint: a
/// longer charge before the piece arrives, a wider and taller beam, flanking columns, a
/// bloom, a flash, a deeper ladder to tick through, and the shimmer. Common gets almost none
/// of it and is off the screen in about two thirds of the time.
private struct Staging {
    let dim: Double
    let beamPeak: Double
    let beamWidth: CGFloat
    /// Share of the screen height the beam stands.
    let beamLength: CGFloat
    let beamRiseTime: Double
    let flanks: Bool
    let bloom: Bool
    let bloomWidth: CGFloat
    let flash: Double
    let lift: CGFloat
    let shimmer: Bool
    let strikeTick: Bool
    let ladderDepth: Int
    /// Seconds of beam before the piece begins drawing.
    let charge: Double
    let drawTime: Double

    static func `for`(_ rarity: Rarity) -> Staging {
        switch rarity {
        case .none, .common:
            return Staging(dim: 0.30, beamPeak: 0.10, beamWidth: 26, beamLength: 0.86,
                           beamRiseTime: 0.20,
                           flanks: false, bloom: false, bloomWidth: 0, flash: 0,
                           lift: 1.006, shimmer: false, strikeTick: false, ladderDepth: 0,
                           charge: 0.06, drawTime: 0.34)
        case .rare:
            return Staging(dim: 0.45, beamPeak: 0.26, beamWidth: 34, beamLength: 0.86,
                           beamRiseTime: 0.24,
                           flanks: false, bloom: true, bloomWidth: 2, flash: 0.08,
                           lift: 1.014, shimmer: true, strikeTick: false, ladderDepth: 1,
                           charge: 0.13, drawTime: 0.38)
        case .epic:
            return Staging(dim: 0.58, beamPeak: 0.34, beamWidth: 44, beamLength: 0.86,
                           beamRiseTime: 0.28,
                           flanks: false, bloom: true, bloomWidth: 2.5, flash: 0.13,
                           lift: 1.020, shimmer: true, strikeTick: true, ladderDepth: 2,
                           charge: 0.19, drawTime: 0.40)
        case .legendary:
            return Staging(dim: 0.70, beamPeak: 0.44, beamWidth: 54, beamLength: 0.86,
                           beamRiseTime: 0.32,
                           flanks: true, bloom: true, bloomWidth: 3, flash: 0.18,
                           lift: 1.028, shimmer: true, strikeTick: true, ladderDepth: 3,
                           charge: 0.25, drawTime: 0.42)
        case .mythic:
            // The top of the ladder: the beam stands the full height and a little longer,
            // the frame goes darker, the impact lifts harder. ~1.4 s end to end.
            return Staging(dim: 0.78, beamPeak: 0.52, beamWidth: 64, beamLength: 0.98,
                           beamRiseTime: 0.36,
                           flanks: true, bloom: true, bloomWidth: 3.5, flash: 0.20,
                           lift: 1.034, shimmer: true, strikeTick: true, ladderDepth: 3,
                           charge: 0.30, drawTime: 0.42)
        }
    }
}

/// The beam, drawn once into a single `Canvas` rather than as a stack of blurred views: one
/// layer, one blur filter, no compositing tree. Its rise and fade are applied by the caller
/// through animatable modifiers, so the canvas itself never re-renders per frame.
private struct BeamColumn: View {
    let colour: Color
    let width: CGFloat
    let flanks: Bool

    var body: some View {
        Canvas { ctx, size in
            ctx.addFilter(.blur(radius: 16))
            column(&ctx, size: size, x: size.width / 2, w: width, peak: 1)
            if flanks {
                column(&ctx, size: size, x: size.width / 2 - width * 1.6, w: width * 0.32, peak: 0.5)
                column(&ctx, size: size, x: size.width / 2 + width * 1.6, w: width * 0.32, peak: 0.5)
            }
        }
        .accessibilityHidden(true)
    }

    private func column(_ ctx: inout GraphicsContext, size: CGSize,
                        x: CGFloat, w: CGFloat, peak: Double) {
        let rect = CGRect(x: x - w / 2, y: 0, width: w, height: size.height)
        let shading = GraphicsContext.Shading.linearGradient(
            Gradient(stops: [
                .init(color: colour.opacity(0), location: 0),
                .init(color: colour.opacity(peak * 0.65), location: 0.34),
                .init(color: colour.opacity(peak), location: 0.52),
                .init(color: colour.opacity(peak * 0.5), location: 0.72),
                .init(color: colour.opacity(0), location: 1)
            ]),
            startPoint: CGPoint(x: 0, y: 0),
            endPoint: CGPoint(x: 0, y: size.height))
        ctx.fill(Path(roundedRect: rect, cornerRadius: w / 2), with: shading)
    }
}
