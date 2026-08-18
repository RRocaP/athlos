//  Armour.swift — Chassis
//  The six-slot set: its copy, its thresholds, and the rules that rank it.
//  A rank is never granted by anything but a real quantity out of the log.
//
//  THE LADDER — per slot, per tier. Every cell is a threshold on that slot's own measured
//  quantity; a slot's rank is the highest tier whose threshold its quantity clears. Mythic,
//  on every slot, additionally asks the ARC of the whole log (`ArmourEvaluator.arcSealed`
//  / `arcStreak`): at least 54 sessions sealed and a longest run of at least 10 consecutive
//  training weeks. The arc is read off the Kabuto's and the Kusazuri's own quantities, so
//  nothing new is measured.
//
//                          Normal   Magic    Rare   Legendary   Mythic (+ arc)
//    Kabuto    sealed           1      15      30        45          60
//    Dō        tonnage (t)      5      35      70       100         120
//    Kusazuri  week streak      2       4       7        10          12
//    Kote L    working sets    25     120     240       330         390
//    Kote R    records          1       6      14        20          25
//    Suneate   leg sets        40     110     190       250         300
//
//  Why these numbers. Five sessions a week, done as written, is 418 main sets, 328 leg
//  sets, 31 records, ~146 t at the seeded log's maxes, 60 seals and a 12-week run. On that pace
//  every slot is Legendary by week 10, every Mythic ceiling clears in weeks 9–11, and the
//  arc lands in week 11 (54 sealed) — so Mythic is the last fortnight, and the full Mythic
//  set is exactly the programme completed: the Kabuto's 60 is every session, the Kusazuri's
//  12 is every week. Ceilings sit at 90–95 % of the perfect run, which forgives a short
//  session or a dropped accessory but never a skipped fortnight. Four sessions a week
//  reaches the same ranks three weeks later; nothing here rewards cramming, because every
//  quantity accumulates one session at a time and the streak accumulates one week at a time.
//
//  Honesty guards. A rank, once earned, is never taken back: `evaluate` keeps the high-water
//  mark, so a missed week (which does not touch a *longest* run) or an unlogged set costs
//  nothing already shown. Deload and taper weeks are sessions like any other and count in
//  full; a rest day is invisible to a weekly streak. A "next" line names exactly one owed
//  quantity and can never read "0 more" while the rank stays put — see `ArmourGoal`.

import Foundation

public enum ArmourCatalogue {

    public static let pieces: [ArmourPiece] = [
        ArmourPiece(
            slot: .men, name: "Kabuto", japaneseGloss: "helm",
            unlockLine: "Seal your first session", quantityLabel: "sealed",
            definition: "Sessions you have sealed, out of sixty.",
            lockedFlavour: "Unforged. The head stays bare.",
            flavourByRank: [
                "Hemp cloth, sashiko-stitched. It covers the head and stops nothing.",
                "A leather cap bound over the hood. The first hard thing you have worn.",
                "Scale plates on a laced frame. It sits low and it sits heavy.",
                "Solid bowl, gold maedate, menpo beneath it. The face is no longer available.",
                "The bowl again, in vermilion. Every session of the programme is under it."],
            thresholds: [1, 15, 30, 45, 60], unit: .count),
        ArmourPiece(
            slot: .dou, name: "Dō", japaneseGloss: "cuirass",
            unlockLine: "Move 5 tonnes of barbell", quantityLabel: "tonnage",
            definition: "Kilos moved on the main lifts — weight times reps, every working set.",
            lockedFlavour: "Unforged. The chest is open.",
            flavourByRank: [
                "A plain hemp jacket, cord-tied. Every mark on it is yours.",
                "Lacquered panels laced across the chest. It has weight now, and the weight was earned.",
                "Hundreds of kozane on purple lacing. Nobody would call this clothing.",
                "One piece of black lacquer, gold-seamed. Nothing about it is provisional.",
                "Vermilion over the black, gold at every seam. Same plate — the difference is the weeks it was worn without a gap."],
            thresholds: [5000, 35000, 70000, 100000, 120000], unit: .kilograms),
        ArmourPiece(
            slot: .tare, name: "Kusazuri", japaneseGloss: "thigh guards",
            unlockLine: "Train two weeks in a row", quantityLabel: "week streak",
            definition: "Your longest run of consecutive weeks with a session in them.",
            lockedFlavour: "Unforged. Nothing hangs at the hip.",
            flavourByRank: [
                "Cloth panels, cord-tied. They move when you move. Nothing more is asked of them.",
                "Leather bound over the panels. They hang heavier and hold their shape.",
                "Four laced panels at the hip. They swing with the stride and settle.",
                "Lacquered tassets, gold-edged, hung to the knee.",
                "Red tassets, gold-edged. They hung there for the whole run, and the run was never broken."],
            thresholds: [2, 4, 7, 10, 12], unit: .weeks),
        ArmourPiece(
            slot: .koteL, name: "Kote", japaneseGloss: "left sleeve",
            unlockLine: "Log 25 working sets", quantityLabel: "working sets",
            definition: "Sets logged on the main lifts. Accessories do not count.",
            lockedFlavour: "Unforged. The left arm is bare.",
            flavourByRank: [
                "A sleeve. Undyed, unbound, already fraying at the cuff.",
                "Leather plates sewn along the forearm. Indigo, and darkening.",
                "Scaled to the elbow, laced in a colour commoners were forbidden.",
                "Full sleeve, plate to the knuckle.",
                "The full sleeve, red-lacquered. The work that was written got done, week after week."],
            thresholds: [25, 120, 240, 330, 390], unit: .count),
        ArmourPiece(
            slot: .koteR, name: "Kote", japaneseGloss: "right sleeve",
            unlockLine: "Set your first PR", quantityLabel: "records",
            definition: "Times a lift beat its own best estimated 1RM.",
            lockedFlavour: "Unforged. The right arm is bare.",
            flavourByRank: [
                "The other sleeve. It wears out first — that hand works harder.",
                "The same plates, tighter lacing. The grip hand gets the better work.",
                "Scaled to the elbow, and worn thin across the palm.",
                "The same again, and the gold is gone from the grip.",
                "The grip hand's sleeve, in vermilion. The records on it were not one good day; they came from turning up."],
            thresholds: [1, 6, 14, 20, 25], unit: .count),
        ArmourPiece(
            slot: .sune, name: "Suneate", japaneseGloss: "greaves",
            unlockLine: "Log 40 squat or hinge sets", quantityLabel: "leg sets",
            definition: "Squat and hinge working sets, counted only in sessions you sealed.",
            lockedFlavour: "Unforged. The shins are bare.",
            flavourByRank: [
                "Wrapped cloth to the knee. Warmth, not protection.",
                "Splints laced down the shin. Cloth is behind you.",
                "Plated shins on odoshi lacing. Every step announces itself.",
                "Plate greaves, gold-fitted. Made to be stood in for a long time.",
                "Red greaves, gold-fitted. They were stood in week after week, without a break."],
            thresholds: [40, 110, 190, 250, 300], unit: .count)
    ]

    public static func piece(_ slot: ArmourSlot) -> ArmourPiece {
        pieces.first { $0.slot == slot } ?? pieces[0]
    }
}

/// What stands between a slot and its next rank: one measured quantity against one published
/// threshold. Exactly one at a time — the piece's own quantity until it clears the bar, then
/// whichever half of the arc is still short — so a "next" line can never read "0 more" while
/// the rank stays where it is.
public struct ArmourGoal: Hashable, Sendable {
    /// The rank it buys.
    public let rarity: Rarity
    /// Whose quantity is measured: the piece's own slot, or `.men` / `.tare` for the arc.
    public let measured: ArmourSlot
    public let have: Double
    public let need: Double
    /// The threshold beneath, so a bar can start where the current rank started. 0 for the arc.
    public let floor: Double
    /// True when the piece has cleared its own ceiling and only the arc is owed.
    public let isArc: Bool

    public var remaining: Double { max(0, need - have) }

    /// 0…1 between `floor` and `need`.
    public var fraction: Double {
        need > floor ? min(1, max(0, (have - floor) / (need - floor))) : 1
    }

    /// One flat sentence. "3 more sealed → Mythic" · "10 weeks in a row → Legendary".
    /// A streak is stated as its target, not a delta: the run that counts may not be the
    /// current one.
    public var line: String {
        let piece = ArmourCatalogue.piece(measured)
        let tier = rarity.lootLabel ?? ""
        if piece.unit == .weeks { return "\(Int(need)) weeks in a row → \(tier)" }
        return "\(piece.format(remaining)) more \(piece.quantityLabel) → \(tier)"
    }
}

/// One slot's current standing, ready to render. Every number came out of the log.
public struct ArmourStanding: Hashable, Sendable, Identifiable {
    public let slot: ArmourSlot
    public let rarity: Rarity
    public let value: Double
    public let formattedValue: String
    public let flavour: String
    /// Two "affix" rows: a number and its label.
    public let affixes: [Affix]
    /// The one requirement for the next rank. nil at Mythic.
    public let goal: ArmourGoal?

    /// `goal?.line`. nil at Mythic.
    public var nextLine: String? { goal?.line }

    public var id: String { slot.rawValue }
    public var piece: ArmourPiece { ArmourCatalogue.piece(slot) }

    public struct Affix: Hashable, Sendable {
        public let value: String
        public let label: String
        public init(_ value: String, _ label: String) { self.value = value; self.label = label }
    }

    /// - Parameters:
    ///   - rarity: the rank the slot shows now, after the high-water rule.
    ///   - metrics: raw earned quantity per slot, straight from `DerivedMetrics`.
    public init(slot: ArmourSlot, rarity: Rarity, metrics: [ArmourSlot: Double]) {
        let piece = ArmourCatalogue.piece(slot)
        let value = metrics[slot] ?? 0
        let goal = ArmourEvaluator.goal(slot, rarity: rarity, metrics: metrics)

        var affixes = [Affix(piece.format(value), piece.quantityLabel)]
        if let goal {
            let measured = ArmourCatalogue.piece(goal.measured)
            let tier = (goal.rarity.lootLabel ?? "").lowercased()
            affixes.append(Affix(measured.format(goal.need),
                                 goal.isArc ? "\(measured.quantityLabel) to \(tier)" : "to \(tier)"))
        } else {
            affixes.append(Affix("—", "at peak"))
        }

        self.slot = slot
        self.rarity = rarity
        self.value = value
        self.formattedValue = piece.format(value)
        self.flavour = piece.flavour(for: rarity)
        self.affixes = affixes
        self.goal = goal
    }
}

/// Applies the ladder: five thresholds on a piece's own quantity, the arc gate at the top,
/// and the high-water rule — a metric that can fall must never take a piece back.
public enum ArmourEvaluator {

    /// The arc. Mythic on any slot asks this of the whole log, on top of the piece's own
    /// ceiling: sessions sealed out of sixty, and the longest run of consecutive training
    /// weeks. Both only ever grow, so a broken run costs nothing already earned.
    public static let arcSealed: Double = 54
    public static let arcStreak: Double = 10

    public static func arcMet(_ metrics: [ArmourSlot: Double]) -> Bool {
        (metrics[.men] ?? 0) >= arcSealed && (metrics[.tare] ?? 0) >= arcStreak
    }

    /// The rank a slot's quantity buys right now, before the high-water rule.
    public static func rawRarity(_ slot: ArmourSlot, metrics: [ArmourSlot: Double]) -> Rarity {
        let own = ArmourCatalogue.piece(slot).rawRarity(for: metrics[slot] ?? 0)
        return own == .mythic && !arcMet(metrics) ? .legendary : own
    }

    /// - Parameters:
    ///   - metrics: raw earned quantity per slot, straight from `DerivedMetrics`.
    ///   - highWater: the best rank each slot has ever reached (persisted).
    /// - Returns: the rank each slot shows now, and the high-water to persist.
    public static func evaluate(metrics: [ArmourSlot: Double],
                                highWater: [ArmourSlot: Rarity]) -> (ranks: [ArmourSlot: Rarity],
                                                                     highWater: [ArmourSlot: Rarity]) {
        var ranks: [ArmourSlot: Rarity] = [:]
        var water = highWater
        for slot in ArmourSlot.allCases {
            let raw = rawRarity(slot, metrics: metrics)
            let best = max(raw, water[slot] ?? .none)
            // An unforged slot is recorded by its absence, not by a `.none` entry. Writing
            // `.none` would put six meaningless keys in the persisted document and make a
            // freshly reset log unequal to a new one.
            water[slot] = best == .none ? nil : best
            ranks[slot] = best
        }
        return (ranks, water)
    }

    /// The set tier is the FLOOR of the six — the weakest habit holds the set back.
    public static func setRarity(_ ranks: [ArmourSlot: Rarity]) -> Rarity {
        ArmourSlot.allCases.map { ranks[$0] ?? .none }.min() ?? .none
    }

    /// The one thing a slot is short of for its next rank: its own quantity while that is
    /// under the next threshold, otherwise the first half of the arc that is short. nil at
    /// Mythic, and nil in the impossible case that everything is met (the rank would be
    /// Mythic).
    public static func goal(_ slot: ArmourSlot, rarity: Rarity,
                            metrics: [ArmourSlot: Double]) -> ArmourGoal? {
        guard let next = rarity.next else { return nil }
        let piece = ArmourCatalogue.piece(slot)
        let have = metrics[slot] ?? 0
        guard let need = piece.threshold(for: next) else { return nil }
        if have < need {
            return ArmourGoal(rarity: next, measured: slot, have: have, need: need,
                              floor: piece.threshold(for: rarity) ?? 0, isArc: false)
        }
        for (measured, need) in [(ArmourSlot.men, arcSealed), (.tare, arcStreak)]
        where (metrics[measured] ?? 0) < need {
            return ArmourGoal(rarity: next, measured: measured, have: metrics[measured] ?? 0,
                              need: need, floor: 0, isArc: true)
        }
        return nil
    }
}

/// Something newly earned that the athlete has not been shown yet.
public enum RevealEvent: Hashable, Sendable, Identifiable {
    case piece(slot: ArmourSlot, rarity: Rarity)
    case set(rarity: Rarity)

    public var id: String {
        switch self {
        case let .piece(s, r): return "piece-\(s.rawValue)-\(r.rawValue)"
        case let .set(r):      return "set-\(r.rawValue)"
        }
    }
}
