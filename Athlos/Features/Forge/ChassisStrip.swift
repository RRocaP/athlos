//  ChassisStrip.swift — Chassis · Features/Forge
//  The one-second home read, and the reason he opens the app tomorrow.
//
//  It is a character sheet, not a stat row. The difference is that a character sheet has a
//  subject: the figure is the largest object on it, it stands in a tier-coloured field, and
//  every number underneath is an attribute *of that figure* rather than a metric filed next
//  to it. Six pips under the shoulders say how much of the set exists. One line at the
//  bottom says exactly what buys the next piece, in the piece's own unit — "17 more sealed
//  → Epic" — because a distance you can name is a distance you can close.
//
//  Fixed vertical order, and nothing else on the surface:
//
//    1. the tier band — the set's word, in the set's colour, with the six pips;
//    2. the armour, standing in its own light, with the slot nearest an upgrade ghosted one
//       tier ahead behind itself — he sees what is coming;
//    3. the next session, the largest type on the screen, with its button. The reward layer
//       never delays, gates or decorates this;
//    4. the twelve-week ribbon;
//    5. exactly one threshold — the smallest remaining distance across all six slots — with
//       the slot's own icon and a rail in the colour of the tier it is reaching for.
//
//  One reachable thing is a reason to come back tomorrow. Six is a chore list. That is why
//  there is one line here and not a wall of progress bars, and it is honest: it is a
//  subtraction of two numbers that both came out of the log.
//
//  Motion budget: the figure draws itself on in 0.55 s and the ribbon rises behind it, once,
//  keyed to the ranks — not to appearance — so switching tabs does not replay it. Under
//  Reduce Motion both are already finished on the first frame. Nothing on this screen loops.

import SwiftUI

struct ChassisStrip: View {
    @Environment(AppStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let onStart: () -> Void

    @State private var draw: CGFloat = 0

    private var ranks: [ArmourSlot: Rarity] { store.ranks }
    private var standings: [ArmourStanding] { ArmourSlot.allCases.map { store.standing($0) } }
    private var meta: SessionMeta { store.todayMeta }
    private var setRarity: Rarity { ForgeReadings.setRarity(ranks) }
    private var nearest: ArmourStanding? { ForgeReadings.nearest(standings) }

    /// Changes only when a rank does. The draw-on is keyed to this, so the figure is drawn
    /// when there is something new to draw and is simply *there* the rest of the time.
    private var rankSignature: String {
        ArmourSlot.allCases.map { String((ranks[$0] ?? .none).rawValue) }.joined()
    }

    /// Sealed sessions per programme week — the ribbon's only input, counted from the log.
    private var sessionsByWeek: [Int] {
        var out = Array(repeating: 0, count: 12)
        for roll in store.derived.sessions where roll.isSealed {
            let w = roll.week - 1
            if out.indices.contains(w) { out[w] += 1 }
        }
        return out
    }

    var body: some View {
        VStack(spacing: Space.l) {
            tierBand
            figure
            session
            Button(store.derived.stats.sealed == 0 ? "Begin" : "Open", action: onStart)
                .buttonStyle(.chassisPrimary)
            ribbon
            threshold
        }
        .padding(.horizontal, Metrics.gutter)
        .padding(.vertical, Space.xl)
        .task(id: rankSignature) {
            guard !reduceMotion else { draw = 1; return }
            draw = 0
            try? await Task.sleep(nanoseconds: 60_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.55)) { draw = 1 }
        }
    }

    // MARK: 1 — the tier band

    /// The set's word in the set's colour, and six pips for the six slots. The floor rule is
    /// visible here without being explained: the word is the weakest piece, and the pips show
    /// which ones are already past it.
    private var tierBand: some View {
        VStack(spacing: Space.s) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s) {
                Text("Standing")
                    .chassisLabelStyle()
                    .foregroundStyle(CH.textTertiary)
                Spacer(minLength: Space.s)
                Text(setRarity.lootLabel ?? "Unforged")
                    .chassisLabelCapsStyle()
                    .foregroundStyle(setRarity == .none ? CH.textTertiary : CH.rarity(setRarity))
            }
            pips
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(setRarity.lootLabel ?? "Unforged") set. "
            + "\(ForgeReadings.forgedCount(ranks)) of six pieces forged.")
    }

    private var pips: some View {
        HStack(spacing: Space.xs) {
            ForEach(ArmourSlot.allCases) { slot in
                let rank = ranks[slot] ?? .none
                Capsule(style: .continuous)
                    .fill(rank == .none ? Color.clear : CH.rarity(rank))
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(rank == .none ? CH.separator : .clear,
                                          lineWidth: Metrics.hairline)
                    }
                    .frame(height: 5)
                    // A Mythic pip is lit; the ladder reads at 5pt without a word.
                    .shadow(color: rank == .mythic ? CH.rarityMythic.opacity(0.7) : .clear,
                            radius: 3)
            }
        }
        .accessibilityHidden(true)
    }

    // MARK: 2 — the subject

    /// The figure stands in a field of its own tier colour. The field is static and faint —
    /// it is a floor light, not an effect — and it is absent entirely while nothing is
    /// forged, because an unforged set has earned no light.
    private var figure: some View {
        ArmourFigureView(ranks: ranks,
                         ghostSlot: nearest?.slot,
                         strokeWidth: 1.5,
                         drawProgress: draw)
            .frame(height: 132)
            .background {
                if setRarity != .none {
                    RadialGradient(
                        colors: [CH.rarity(setRarity).opacity(0.16), .clear],
                        center: .center, startRadius: 4, endRadius: 130)
                    .allowsHitTesting(false)
                }
            }
    }

    // MARK: 3 — the session, and the way in

    private var session: some View {
        VStack(spacing: Space.xs) {
            Text("Session \(meta.letter.rawValue) · Week \(meta.week)")
                .chassisDisplayStyle()
                .foregroundStyle(CH.textPrimary)
                .multilineTextAlignment(.center)
            Text("\(store.derived.stats.sealed) / \(totalSessions) sealed")
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: 4 — the twelve weeks

    private var ribbon: some View {
        VStack(spacing: Space.s) {
            ConsistencyRibbon(sessionsByWeek: sessionsByWeek,
                              currentWeekIndex: max(0, min(11, meta.week - 1)))
            WeekPrompt(currentWeekIsEmpty: store.loadRead.atRisk,
                       sealedSessions: store.derived.stats.sealed)
        }
    }

    // MARK: 5 — the one threshold

    /// The nearest unlock, named in full: the piece it belongs to, the exact remaining
    /// quantity in that piece's own unit, and the tier it buys. The rail behind it is the
    /// share of the way there, and it is drawn in the colour of the tier being *reached for*
    /// — not the one already held, which is the whole point of showing it.
    @ViewBuilder
    private var threshold: some View {
        if let standing = nearest,
           let line = standing.nextLine,
           let target = standing.rarity.next {
            HStack(spacing: Space.m) {
                ArmourPieceView(slot: standing.slot,
                                rarity: standing.rarity,
                                cropped: true,
                                strokeWidth: 1.4)
                    .frame(width: 34, height: 34)
                    .padding(Space.xs)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                            .fill(CH.bgWell)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                            .strokeBorder(CH.rarity(target).opacity(0.35),
                                          lineWidth: Metrics.hairline)
                    )

                VStack(alignment: .leading, spacing: Space.s) {
                    Text(line)
                        .font(.chassisCallout)
                        .foregroundStyle(CH.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    ChassisProgressRail(
                        fraction: ForgeReadings.closeness(standing) ?? 0,
                        tint: CH.rarity(target),
                        height: 4)
                }
                Spacer(minLength: 0)
            }
            .padding(Metrics.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(CH.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                            .strokeBorder(CH.separator, lineWidth: Metrics.strokeWidth)
                    )
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Next unlock. \(standing.piece.name). \(line).")
        }
    }
}
