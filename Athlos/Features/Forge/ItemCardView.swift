//  ItemCardView.swift — Chassis · Features/Forge
//  One slot, as a loot card.
//
//  The card is laid out the way an ARPG item is, because that shape is genuinely good at
//  ranking information: art, then identity, then the one big number, then the affixes, then
//  the flavour. The difference is that every number here came out of the log.
//
//    hero art     the piece itself, drawn at its current tier, on its own tier aura
//    name         in the tier colour, at the tier's weight and tracking
//    type line    slot gloss · tier material — "helm · Lamellar"
//    headline     the earned quantity, labelled with the quantity's own name and its
//                 definition underneath. There is no "item power": the item power IS the
//                 tonnage, or the sealed sessions, or the streak.
//    stat rail    two or three true lines — the threshold this tier cleared, the threshold
//                 above it, and what is still owed
//    flavour      the piece's own line for the tier it stands at
//
//  Zero reads as zero. An unforged slot shows the real quantity it has earned so far — "0",
//  "0 kg", "0 wk" — never an em-dash standing in for a number, and never a progress bar at
//  3%. What it shows instead of a payoff is the requirement: the one sentence that forges it.
//
//  Every string on the plate uses `RarityStyle.bodyInk` or brighter. `CH.textTertiary` is
//  banned here — it measures 3.81:1 on the Epic plate. See RarityStyle.swift for the table.

import SwiftUI

struct ItemCardView: View {
    let standing: ArmourStanding
    let onInspect: () -> Void

    private var rarity: Rarity { standing.rarity }
    private var piece: ArmourPiece { standing.piece }
    private var isForged: Bool { rarity != .none }
    private var spec: RarityStyle.Spec { RarityStyle.spec(rarity) }

    var body: some View {
        Button(action: onInspect) {
            VStack(alignment: .leading, spacing: Space.m) {
                identity
                headline
                statRail
                flavour
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Metrics.cardPadding)
            .rarityCardSurface(rarity)
        }
        .buttonStyle(LootCardPressStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityText)
        .accessibilityHint("Inspect this piece")
    }

    // MARK: Identity — art, name, type line, tier chip

    private var identity: some View {
        HStack(alignment: .top, spacing: Space.m) {
            hero
            VStack(alignment: .leading, spacing: Space.xxs) {
                if spec.living {
                    MythicFoilText(text: piece.name, font: spec.nameFont,
                                   weight: spec.nameWeight, tracking: spec.nameTracking)
                } else {
                    Text(piece.name)
                        .font(spec.nameFont)
                        .fontWeight(spec.nameWeight)
                        .tracking(spec.nameTracking)
                        .foregroundStyle(RarityStyle.nameInk(rarity))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(typeLine)
                    .font(.chassisCaption)
                    .foregroundStyle(RarityStyle.bodyInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Space.s)
            tierChip
        }
    }

    /// The hero art area: the piece drawn at the tier it actually stands at, on a well that
    /// darkens the plate, over the tier's own shallow aura.
    private var hero: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                .fill(RarityStyle.wellFill)
            RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                .fill(ForgeMaterial.aura(rarity, endRadius: 46))
            RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                .strokeBorder(RarityStyle.rimStroke(rarity), lineWidth: Metrics.hairline)
            ArmourHeroView(slot: standing.slot, rarity: rarity)
                .padding(Space.xs)
        }
        .frame(width: 76, height: 76)
    }

    private var typeLine: String {
        let material = rarity.tierName ?? "unforged"
        return "\(piece.japaneseGloss) · \(material)"
    }

    private var tierChip: some View {
        Text(RarityStyle.tierWord(rarity))
            .chassisLabelCapsStyle()
            .foregroundStyle(isForged ? CH.rarity(rarity) : RarityStyle.bodyInk)
            .padding(.horizontal, Space.s)
            .padding(.vertical, Space.xxs)
            .background(
                Capsule()
                    .fill(spec.living ? CH.rarityWash(rarity) : Color.clear)   // Mythic: a lit chip
                    .overlay(Capsule().strokeBorder(
                        isForged ? CH.rarity(rarity).opacity(0.45) : CH.separator,
                        lineWidth: Metrics.hairline))
            )
            .layoutPriority(1)
    }

    // MARK: The one big number
    //
    // Labelled twice: the quantity's own name in caps above it, and the log's definition of
    // that quantity underneath. Nothing is scaled, curved or converted into points.

    private var headline: some View {
        VStack(alignment: .leading, spacing: Space.xxs) {
            Text(piece.quantityLabel)
                .chassisLabelCapsStyle()
                .foregroundStyle(isForged ? CH.rarity(rarity) : RarityStyle.bodyInk)
            Text(standing.formattedValue)
                .chassisStatStyle()
                .foregroundStyle(RarityStyle.strongInk)
            Text(piece.definition)
                .font(.chassisCaption)
                .foregroundStyle(RarityStyle.bodyInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Stat rail

    private var statRail: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if isForged {
                ForEach(Array(statLines.enumerated()), id: \.offset) { _, line in
                    statRow(line.label, line.value)
                }
                if let next = standing.nextLine {
                    nextRow(next)
                }
            } else {
                requirementRow
            }
        }
        .padding(Space.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                .fill(RarityStyle.railFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Radius.well, style: .continuous)
                .strokeBorder(RarityStyle.rimStroke(rarity), lineWidth: Metrics.hairline)
        )
    }

    /// Two true lines: the published threshold this tier cleared, and the one above it.
    /// Both come from the piece's own table; neither is a projection.
    private var statLines: [(label: String, value: String)] {
        var lines: [(String, String)] = []
        if let cleared = piece.threshold(for: rarity), let word = rarity.lootLabel {
            lines.append(("\(word.lowercased()) at", piece.format(cleared)))
        }
        if let next = rarity.next, let ceiling = piece.threshold(for: next),
           let word = next.lootLabel {
            lines.append(("\(word.lowercased()) at", piece.format(ceiling)))
        } else {
            lines.append(("at peak", "—"))
        }
        return lines
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.s) {
            Text(label)
                .font(.chassisCaption)
                .foregroundStyle(RarityStyle.bodyInk)
            Spacer(minLength: Space.s)
            Text(value)
                .font(.chassisNumberSmall)
                .foregroundStyle(RarityStyle.strongInk)
        }
    }

    /// What is still owed, and how far between the two thresholds the slot stands. The bar
    /// only ever appears when both of its ends are real thresholds.
    private func nextRow(_ next: String) -> some View {
        VStack(alignment: .leading, spacing: Space.s) {
            if let fraction = ForgeReadings.progressToNext(standing) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(CH.separator)
                        Capsule()
                            .fill(CH.rarity(rarity))
                            .frame(width: max(0, geo.size.width * fraction))
                    }
                }
                .frame(height: 3)
            }
            Text(next)
                .font(.chassisCaption)
                .foregroundStyle(RarityStyle.bodyInk)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// A locked slot states the condition, not the reward. No bar, no percentage, no tease
    /// of the tier it would become.
    private var requirementRow: some View {
        Label(piece.unlockLine, systemImage: "lock.fill")
            .font(.chassisLabel)
            .tracking(0.4)
            .foregroundStyle(RarityStyle.bodyInk)
            .labelStyle(.titleAndIcon)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Flavour

    private var flavour: some View {
        Text(standing.flavour)
            .font(.chassisCallout)
            .italic()
            .lineSpacing(3)
            .foregroundStyle(RarityStyle.bodyInk)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: Accessibility

    private var accessibilityText: String {
        let quantity = "\(standing.formattedValue) \(piece.quantityLabel)"
        guard isForged else {
            return "\(piece.name), unforged. \(quantity). \(piece.unlockLine)."
        }
        let tier = rarity.lootLabel ?? ""
        let next = standing.nextLine.map { ". \($0)" } ?? ""
        return "\(piece.name), \(tier). \(quantity)\(next)."
    }
}

/// A loot card presses like a physical thing, not a link. Prefixed so it cannot collide
/// with the logging loop's own press style.
struct LootCardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}
