//  Domain.swift — Chassis
//  Core value types. No UIKit, no SwiftUI, no Foundation beyond Foundation.
//  Every type here is a struct or enum, Codable, Sendable, and free of illegal states.

import Foundation

// MARK: - Movement patterns & lifts

/// The load engine reads patterns, never exercise names.
public enum MovementPattern: String, Codable, Sendable, CaseIterable {
    case squat, hinge, press, vpull, hpull, carry

    /// Prose name used by the coach ("You have logged 40% of `squat work`").
    public var coachNoun: String {
        switch self {
        case .squat: return "squat work"
        case .hinge: return "hinge work"
        case .press: return "pressing"
        case .vpull: return "chin-ups and pull-ups"
        case .hpull: return "rows"
        case .carry: return "the carries"
        }
    }
}

/// The five barbell lifts the programme prescribes by percentage of training max.
public enum Lift: String, Codable, Sendable, CaseIterable, Identifiable {
    case squat, front, bench, dead, press

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .squat: return "Back squat"
        case .front: return "Front squat"
        case .bench: return "Bench press"
        case .dead:  return "Deadlift"
        case .press: return "Overhead press"
        }
    }

    public var pattern: MovementPattern {
        switch self {
        case .squat, .front: return .squat
        case .bench, .press: return .press
        case .dead:          return .hinge
        }
    }

    /// Largest single-session load increase the coach may ever propose, in kg.
    public var coachCeiling: Double {
        switch self {
        case .squat, .front, .dead: return 5
        case .bench, .press:        return 2.5
        }
    }
}

/// Every barbell in the programme is a 20 kg bar.
public let barWeightKg: Double = 20

// MARK: - Feel

/// How the set felt. Four states, ordered from best to worst — never an Int on the wire.
public enum Feel: String, Codable, Sendable, CaseIterable, Comparable {
    case smooth, solid, hard, grind

    public var label: String { rawValue }

    /// Ordering index. Used by the coach's counters, never persisted.
    public var severity: Int {
        switch self {
        case .smooth: return 0
        case .solid:  return 1
        case .hard:   return 2
        case .grind:  return 3
        }
    }

    public static func < (a: Feel, b: Feel) -> Bool { a.severity < b.severity }
}

// MARK: - Session identity

public let sessionsPerWeek = 5
public let totalSessions   = 60

/// A–E. The programme has no weekdays: sessions run in order, whenever you train.
public enum SessionLetter: String, Codable, Sendable, CaseIterable, Identifiable {
    case a = "A", b = "B", c = "C", d = "D", e = "E"
    public var id: String { rawValue }
}

/// A session's position in the 12-week cycle. Purely derived from its index — never stored.
public struct SessionMeta: Hashable, Sendable {
    public let index: Int          // 0 ..< 60
    public let week: Int           // 1 ... 12
    public let blockIndex: Int     // 0 ... 2
    public let weekInBlock: Int    // 0 ... 3
    public let letter: SessionLetter
    public let isEasy: Bool        // deload week
    public let isTaper: Bool       // week 11: volume cut, intensity held
    public let isTest: Bool        // week 12

    public var block: Block { Programme.blocks[blockIndex] }
    public var template: SessionTemplate { Programme.template(for: letter) }

    public init(index rawIndex: Int) {
        let i = min(totalSessions - 1, max(0, rawIndex))
        let week = i / sessionsPerWeek + 1
        let blockIndex = (week - 1) / 4
        let weekInBlock = (week - 1) % 4
        let test = (week == 12)
        self.index = i
        self.week = week
        self.blockIndex = blockIndex
        self.weekInBlock = weekInBlock
        self.letter = SessionLetter.allCases[i % sessionsPerWeek]
        self.isTest = test
        self.isEasy = (weekInBlock == Programme.blocks[blockIndex].easyWeekInBlock) && !test
        self.isTaper = (weekInBlock == Programme.blocks[blockIndex].taperWeekInBlock) && !test
    }
}

// MARK: - Prescription

/// A prescribed exercise inside one session, already resolved for this week's percentages.
/// `Exercise` is what the UI renders; `PrescribedSet` is one row inside it.
public struct Exercise: Identifiable, Hashable, Sendable {
    public enum Kind: String, Sendable { case main, accessory }

    public let id: String              // "m0", "x0", "a2" — stable, used as the log key
    public let kind: Kind
    public let lift: Lift?             // main only
    public let name: String            // display name (lift label, or accessory name)
    public let setCount: Int
    public let repTarget: Int?         // nil when the rep spec is prose ("6–8", "40 m / side")
    public let repText: String         // always renderable
    public let percentOfTM: Double?    // nil on accessories and the week-12 top single
    public let pattern: MovementPattern?
    public let tag: String?            // "speed"
    public let isBackoff: Bool
    public let isTestTop: Bool
    public let cue: String?
    public let substitution: String?

    /// A hard set counts toward fatigue and pattern coverage. Speed work and neck
    /// isometrics do not.
    public var isHard: Bool { tag != "speed" && !(kind == .accessory && pattern == nil) }

    public var prescribedSets: [PrescribedSet] {
        (0..<setCount).map { PrescribedSet(exerciseID: id, index: $0, repText: repText, repTarget: repTarget) }
    }
}

public struct PrescribedSet: Identifiable, Hashable, Sendable {
    public let exerciseID: String
    public let index: Int
    public let repText: String
    public let repTarget: Int?
    public var id: String { "\(exerciseID)#\(index)" }
}

// MARK: - The log

/// Addresses one logged set. Persisted as its `storageKey` so the JSON stays inspectable.
public struct SetKey: Hashable, Sendable {
    public let session: Int
    public let exerciseID: String
    public let setIndex: Int

    public init(session: Int, exerciseID: String, setIndex: Int) {
        self.session = session
        self.exerciseID = exerciseID
        self.setIndex = setIndex
    }

    public var storageKey: String { "\(session)-\(exerciseID)-\(setIndex)" }
}

/// One completed set. A main-lift set carries weight, reps and feel; an accessory set is
/// a tick — modelled by `.ticked` so an accessory can never pretend to have a weight.
public enum LoggedSet: Codable, Hashable, Sendable {
    case ticked(at: Date?)
    case worked(kg: Double, reps: Int, feel: Feel, at: Date?)
    /// One conditioning piece, logged beside the session. `work` is whatever single number the
    /// machine console offers — kJ, calories, distance — so the first interval block can be
    /// compared against itself across the cycle. It carries no load and never will.
    case conditioned(minutes: Double, work: Double?, feel: Feel, at: Date?)

    public var kg: Double?  { if case let .worked(kg, _, _, _) = self { return kg }; return nil }
    public var reps: Int?   { if case let .worked(_, r, _, _) = self { return r }; return nil }
    public var feel: Feel? {
        switch self {
        case let .worked(_, _, f, _):      return f
        case let .conditioned(_, _, f, _): return f
        case .ticked:                      return nil
        }
    }
    public var minutes: Double? { if case let .conditioned(m, _, _, _) = self { return m }; return nil }
    public var work: Double?    { if case let .conditioned(_, w, _, _) = self { return w }; return nil }
    public var at: Date? {
        switch self {
        case let .ticked(t): return t
        case let .worked(_, _, _, t): return t
        case let .conditioned(_, _, _, t): return t
        }
    }

    /// A set with a zero weight or zero reps carries no maths — it is logged, but it is
    /// never fed to tonnage, e1RM or the coach.
    public var countsTowardLoad: Bool {
        if case let .worked(kg, reps, _, _) = self { return kg > 0 && reps > 0 }
        return false
    }

    // Explicit coding keys keep the JSON flat and human-readable.
    private enum CodingKeys: String, CodingKey { case kind, kg, reps, feel, at, minutes, work }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .ticked(t):
            try c.encode("ticked", forKey: .kind)
            try c.encodeIfPresent(t, forKey: .at)
        case let .conditioned(minutes, work, feel, t):
            try c.encode("conditioned", forKey: .kind)
            try c.encode(minutes, forKey: .minutes)
            try c.encodeIfPresent(work, forKey: .work)
            try c.encode(feel, forKey: .feel)
            try c.encodeIfPresent(t, forKey: .at)
        case let .worked(kg, reps, feel, t):
            try c.encode("worked", forKey: .kind)
            try c.encode(kg, forKey: .kg)
            try c.encode(reps, forKey: .reps)
            try c.encode(feel, forKey: .feel)
            try c.encodeIfPresent(t, forKey: .at)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try c.decode(String.self, forKey: .kind)
        let at = try c.decodeIfPresent(Date.self, forKey: .at)
        if kind == "worked" {
            let kg = max(0, try c.decode(Double.self, forKey: .kg))
            let reps = max(0, try c.decode(Int.self, forKey: .reps))
            let feel = (try? c.decode(Feel.self, forKey: .feel)) ?? .solid
            self = .worked(kg: kg, reps: reps, feel: feel, at: at)
        } else if kind == "conditioned" {
            let minutes = max(0, try c.decode(Double.self, forKey: .minutes))
            let work = (try? c.decodeIfPresent(Double.self, forKey: .work)).flatMap { $0 }
            let feel = (try? c.decode(Feel.self, forKey: .feel)) ?? .solid
            self = .conditioned(minutes: minutes, work: work.map { max(0, $0) }, feel: feel, at: at)
        } else {
            self = .ticked(at: at)
        }
    }
}

// MARK: - Readiness

public enum SleepQuality: String, Codable, Sendable, CaseIterable { case good, ok, poor }
public enum Soreness: String, Codable, Sendable, CaseIterable     { case fresh, normal, beat }
public enum OtherLoad: String, Codable, Sendable, CaseIterable    { case light, normal, heavy }

/// The pre-session check-in. Every field optional — a partial answer is still useful.
public struct ReadinessCheck: Codable, Hashable, Sendable {
    public var sleep: SleepQuality?
    public var soreness: Soreness?
    public var otherLoad: OtherLoad?

    public init(sleep: SleepQuality? = nil, soreness: Soreness? = nil, otherLoad: OtherLoad? = nil) {
        self.sleep = sleep; self.soreness = soreness; self.otherLoad = otherLoad
    }

    public var isEmpty: Bool { sleep == nil && soreness == nil && otherLoad == nil }

    /// 0–3. Each bad answer is one point of drag; the coach reads the total.
    public var drag: Int {
        (sleep == .poor ? 1 : 0) + (soreness == .beat ? 1 : 0) + (otherLoad == .heavy ? 1 : 0)
    }
}

// MARK: - Training max

/// The athlete's entered best set for a lift. The training max is derived, never entered
/// directly, so a number can only exist if a rep range was claimed for it.
public struct TrainingMax: Codable, Hashable, Sendable {
    public var weightKg: Double
    public var reps: Int

    public init(weightKg: Double, reps: Int) {
        self.weightKg = min(500, max(0, weightKg))
        self.reps = min(30, max(0, reps))
    }

    public var isUsable: Bool { weightKg > 0 && reps > 0 }

    /// 90% of the estimated 1RM, rounded to the plate grid. nil when nothing was entered.
    public var trainingMaxKg: Double? {
        guard isUsable else { return nil }
        return LoadMath.roundToPlate(LoadMath.epley1RM(kg: weightKg, reps: reps) * 0.9)
    }
}

// MARK: - Armour

/// The six slots. Each earns its own rank from its own real quantity in the log.
public enum ArmourSlot: String, Codable, Sendable, CaseIterable, Identifiable {
    case men, dou, tare, koteL, koteR, sune
    public var id: String { rawValue }
}

/// Rank 0–5. `none` means unforged; the set's rarity is the floor of the six slots.
///
/// The raw value is what the log persists, so 1–4 keep their meaning across releases and
/// `mythic` (5) is the one tier added above Legendary. The case identifiers are the persisted
/// values' names and the view layer's switch arms — they are not what the athlete reads. The
/// ladder he sees is `lootLabel`: Normal · Magic · Rare · Legendary · Mythic (so `.rare` shows
/// as "Magic" and `.epic` as "Rare"); the material behind each tier is `tierName`.
public enum Rarity: Int, Codable, Sendable, CaseIterable, Comparable {
    case none = 0, common = 1, rare = 2, epic = 3, legendary = 4, mythic = 5

    public static func < (a: Rarity, b: Rarity) -> Bool { a.rawValue < b.rawValue }

    /// The material the tier is made of — the flavour line under the tier word. `none` has none.
    public var tierName: String? {
        switch self {
        case .none:      return nil
        case .common:    return "Hemp"
        case .rare:      return "Reinforced hemp"
        case .epic:      return "Lamellar"
        case .legendary: return "Tōsei-gusoku"
        case .mythic:    return "Shu-urushi"
        }
    }

    public var shortName: String? {
        switch self {
        case .none:      return nil
        case .common:    return "Hemp"
        case .rare:      return "Reinforced"
        case .epic:      return "Lamellar"
        case .legendary: return "Tōsei-gusoku"
        case .mythic:    return "Shu-urushi"
        }
    }

    /// The tier word — the ladder as the athlete reads it.
    public var lootLabel: String? {
        switch self {
        case .none:      return nil
        case .common:    return "Normal"
        case .rare:      return "Magic"
        case .epic:      return "Rare"
        case .legendary: return "Legendary"
        case .mythic:    return "Mythic"
        }
    }

    public var materialNote: String? {
        switch self {
        case .none:      return nil
        case .common:    return "Undyed hemp, cord-tied"
        case .rare:      return "Leather bound over cloth"
        case .epic:      return "Kozane scale on odoshi lacing"
        case .legendary: return "Black lacquer, gold-fitted"
        case .mythic:    return "Vermilion lacquer, gold-fitted, ember-lit"
        }
    }

    public var next: Rarity? { Rarity(rawValue: rawValue + 1) }
}

/// How a slot's quantity is measured. Drives the number formatter and the affix copy.
public enum ArmourMetricUnit: String, Sendable { case count, kilograms, weeks }

/// One piece of armour: its identity, its copy, and the five thresholds that rank it.
public struct ArmourPiece: Identifiable, Hashable, Sendable {
    public let slot: ArmourSlot
    public let name: String            // Kabuto
    public let japaneseGloss: String   // helm
    public let unlockLine: String      // "Seal your first session"
    public let quantityLabel: String   // "sealed"
    public let definition: String
    public let lockedFlavour: String
    public let flavourByRank: [String] // 5 entries, index = rank-1
    public let thresholds: [Double]    // 5 entries, ascending — the slot's own quantity only;
                                       // the arc that Mythic also asks lives in ArmourEvaluator
    public let unit: ArmourMetricUnit

    public var id: String { slot.rawValue }

    public func flavour(for rarity: Rarity) -> String {
        guard rarity != .none else { return lockedFlavour }
        return flavourByRank[min(rarity.rawValue, flavourByRank.count) - 1]
    }

    public func threshold(for rarity: Rarity) -> Double? {
        guard rarity != .none, thresholds.indices.contains(rarity.rawValue - 1) else { return nil }
        return thresholds[rarity.rawValue - 1]
    }

    /// Rarity a raw quantity buys, before the high-water rule is applied.
    public func rawRarity(for value: Double) -> Rarity {
        var r = Rarity.none
        for (i, t) in thresholds.enumerated() where value >= t {
            r = Rarity(rawValue: i + 1) ?? r
        }
        return r
    }

    public func format(_ value: Double) -> String {
        switch unit {
        case .kilograms:
            return value >= 1000 ? LoadMath.trim(value / 1000) + " t" : "\(Int(value.rounded())) kg"
        case .weeks:
            return "\(Int(value.rounded())) wk"
        case .count:
            return "\(Int(value.rounded()))"
        }
    }
}
