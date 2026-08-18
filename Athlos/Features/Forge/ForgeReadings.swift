//  ForgeReadings.swift — Chassis · Features/Forge
//  The arithmetic the reward layer is allowed to do, and the complete list of it.
//
//  The one rule this whole layer obeys: **no number appears that was not earned from a
//  logged set.** There is no XP curve, no projected total, no "almost there" rounding, and
//  no motivational multiplier. Everything below is either a value that came straight out of
//  `ArmourStanding` / `DerivedMetrics`, or a subtraction of two such values.
//
//  Where the web build had `levelFromXp`, there is nothing. XP was a synthetic currency
//  layered over real quantities and it competed with the armour for meaning. The armour
//  *is* the level: six real quantities, and a published threshold for every tier above.

import Foundation

enum ForgeReadings {

    // MARK: Progress toward the next tier
    //
    // The requirement itself is the model's (`ArmourGoal`): the piece's own next threshold,
    // or — once that is cleared, at the top — whichever half of the arc is still owed. The
    // Forge only reads it, so a bar and its sentence can never disagree about what is measured.

    /// How far a slot has come toward its one next requirement, 0…1.
    ///
    /// `nil` at the top tier (there is nothing above it) and `nil` at rank 0 — an unforged
    /// piece shows its forge condition, never a progress bar sitting at 3%.
    static func progressToNext(_ standing: ArmourStanding) -> Double? {
        guard standing.rarity != .none else { return nil }
        return standing.goal?.fraction
    }

    /// How close a slot is to its next requirement, counting from zero for an unforged piece.
    /// Used only to *rank* the slots against each other; it is never displayed as a number.
    static func closeness(_ standing: ArmourStanding) -> Double? {
        standing.goal?.fraction
    }

    /// How much is still owed on a slot, in the unit of whatever is measured, already formatted.
    static func remaining(_ standing: ArmourStanding) -> (amount: String, unit: String, target: String)? {
        guard let goal = standing.goal else { return nil }
        let measured = ArmourCatalogue.piece(goal.measured)
        let target = standing.rarity == .none
            ? standing.piece.name
            : "\(goal.rarity.shortName ?? "") \(standing.piece.name)"
        return (measured.format(goal.remaining), measured.quantityLabel,
                target.trimmingCharacters(in: .whitespaces))
    }

    // MARK: The single nearest thing

    /// The one slot closest to its next threshold. Exactly one — never a list, never six
    /// progress bars. One reachable thing is a reason to come back tomorrow; six is a chore
    /// list.
    static func nearest(_ standings: [ArmourStanding]) -> ArmourStanding? {
        standings
            .compactMap { s -> (Double, ArmourStanding)? in
                guard let c = closeness(s) else { return nil }
                return (c, s)
            }
            .max { $0.0 < $1.0 }?
            .1
    }

    /// The nearest threshold as one flat sentence: a subtraction of two real numbers.
    /// `nil` when every slot is maxed, or when nothing has been logged to measure against.
    static func nearestGoalLine(_ standings: [ArmourStanding]) -> String? {
        guard let s = nearest(standings), let owed = remaining(s) else { return nil }
        return "\(owed.amount) \(owed.unit) from \(owed.target)"
    }

    // MARK: The set

    /// The set tier is the floor of the six. The weakest habit holds the whole set back,
    /// which is the honest reading: a strong squat does not excuse three missing weeks.
    static func setRarity(_ ranks: [ArmourSlot: Rarity]) -> Rarity {
        ArmourSlot.allCases.map { ranks[$0] ?? .none }.min() ?? .none
    }

    static func forgedCount(_ ranks: [ArmourSlot: Rarity]) -> Int {
        ArmourSlot.allCases.filter { (ranks[$0] ?? .none) != .none }.count
    }

    /// Slots already standing above the set floor — the ones the set is waiting on.
    static func slotsAtFloor(_ ranks: [ArmourSlot: Rarity]) -> [ArmourSlot] {
        let floor = setRarity(ranks)
        return ArmourSlot.allCases.filter { (ranks[$0] ?? .none) == floor }
    }
}

// MARK: - What a card says

/// The full text of one reveal card, whichever kind it is. Built in exactly one place so
/// the Forge, the reveal and the inspect sheet cannot drift apart.
struct RevealCardContent {
    let eyebrow: String
    let name: String
    let gloss: String
    let rarity: Rarity
    let rarityLine: String
    let headline: String
    let unit: String
    let affixes: [ArmourStanding.Affix]
    let flavour: String
    /// nil for a set card, which draws the whole figure instead of one slot.
    let slot: ArmourSlot?

    /// A piece: forged for the first time, or reforged into a higher tier.
    init(piece standing: ArmourStanding, isInspect: Bool) {
        let p = standing.piece
        self.slot = standing.slot
        self.rarity = standing.rarity
        self.name = p.name
        self.gloss = p.japaneseGloss
        self.eyebrow = isInspect ? "Inspect"
                     : (standing.rarity == .common ? "Forged" : "Reforged")
        if let loot = standing.rarity.lootLabel, let tier = standing.rarity.shortName {
            self.rarityLine = "\(loot) · \(tier)"
        } else {
            self.rarityLine = "Unforged"
        }
        self.headline = standing.rarity == .none ? "—" : standing.formattedValue
        self.unit = p.quantityLabel
        var rows = standing.affixes
        if let next = standing.nextLine {
            rows.append(ArmourStanding.Affix(next, "next"))
        }
        self.affixes = rows
        self.flavour = standing.flavour
    }

    /// The set reforging — all six pieces standing at the same tier.
    init(set rarity: Rarity, stats: LogStats, isInspect: Bool) {
        self.slot = nil
        self.rarity = rarity
        self.name = rarity.shortName ?? "Unforged"
        self.gloss = rarity.tierName ?? ""
        self.eyebrow = isInspect ? "Inspect" : "Set reforged"
        self.rarityLine = (rarity.lootLabel.map { "\($0) · set complete" }) ?? "Unforged"
        self.headline = "6 / 6"
        self.unit = "pieces at \(rarity.lootLabel?.lowercased() ?? "none")"
        self.affixes = [
            ArmourStanding.Affix("\(stats.sealed) / \(totalSessions)", "sessions sealed"),
            ArmourStanding.Affix("\(LoadMath.trim(stats.tonnage / 1000)) t", "barbell moved"),
            ArmourStanding.Affix("\(stats.mainSets)", "working sets logged")
        ]
        self.flavour = rarity.materialNote ?? ""
    }
}
