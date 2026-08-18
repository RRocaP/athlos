//  TrainingLog.swift — Chassis
//  The whole persisted document. One value, one file, one atomic write.
//  Nothing derived is stored here; everything here was entered by the athlete.

import Foundation

// Dictionary keys stay human-readable in the JSON.
extension Lift: CodingKeyRepresentable {}
extension ArmourSlot: CodingKeyRepresentable {}

public struct BodyweightEntry: Codable, Hashable, Sendable, Identifiable {
    public var date: Date
    public var kg: Double
    public var id: Date { date }
    public init(date: Date, kg: Double) {
        self.date = date
        self.kg = (max(0, kg) * 10).rounded() / 10
    }
}

public struct TrainingLog: Codable, Hashable, Sendable {

    public static let currentSchema = 1

    public var schema: Int = TrainingLog.currentSchema

    /// The session the athlete is on. Train lands here with zero navigation.
    public var cursor: Int = 0

    /// Entered best sets. The training max is derived from these, never typed directly.
    public var maxes: [Lift: TrainingMax] = [:]

    /// Every logged set, keyed by `SetKey.storageKey`.
    public var sets: [String: LoggedSet] = [:]

    /// Conditioning, keyed by "<session>-<itemID>". Kept out of `sets` on purpose: the coach,
    /// the tonnage and the armour must never see a bike ride. Additive, so old files decode.
    public var conditioning: [String: LoggedSet] = [:]

    /// Free-text note per session index.
    public var notes: [Int: String] = [:]

    /// Sessions the athlete sealed, and when.
    public var sealed: [Int: Date] = [:]

    /// Pre-session check-ins.
    public var readiness: [Int: ReadinessCheck] = [:]

    /// The coach's read for a session, frozen once consulted.
    public var coach: [Int: CoachRead] = [:]

    public var bodyweight: [BodyweightEntry] = []

    /// Best rank each slot has ever held. Never decreases.
    public var armourHighWater: [ArmourSlot: Rarity] = [:]

    /// Highest rank per slot the athlete has actually been *shown*.
    public var revealed: [ArmourSlot: Rarity] = [:]

    /// Highest set tier the athlete has been shown.
    public var seenSetRarity: Rarity = .none

    public var skippedSetup: Bool = false

    public init() {}

    // MARK: Accessors

    public subscript(key: SetKey) -> LoggedSet? {
        get { sets[key.storageKey] }
        set { sets[key.storageKey] = newValue }
    }

    public static func conditioningKey(session: Int, itemID: String) -> String { "\(session)-\(itemID)" }

    public func loggedConditioning(session: Int, itemID: String) -> LoggedSet? {
        conditioning[TrainingLog.conditioningKey(session: session, itemID: itemID)]
    }

    public func loggedSet(session: Int, exerciseID: String, setIndex: Int) -> LoggedSet? {
        sets[SetKey(session: session, exerciseID: exerciseID, setIndex: setIndex).storageKey]
    }

    /// Derived training max for a lift, or nil when nothing was entered.
    public func trainingMax(_ lift: Lift) -> Double? { maxes[lift]?.trainingMaxKg }

    public var hasAnyMax: Bool { Lift.allCases.contains { trainingMax($0) != nil } }

    public func isSealed(_ session: Int) -> Bool { sealed[session] != nil }

    /// Prescribed weight for one exercise, after the coach's clamped delta.
    /// Returns nil when the lift has no training max — Chassis never shows an unearned number.
    public func targetKg(session: Int, exercise: Exercise) -> Double? {
        guard let lift = exercise.lift,
              let tm = trainingMax(lift),
              let pct = exercise.percentOfTM, pct > 0 else { return nil }
        var kg = LoadMath.roundToPlate(tm * pct / 100)
        if !exercise.isBackoff, !exercise.isTestTop,
           let delta = coach[session]?.lifts[lift]?.delta {
            let d = (min(5, max(-7.5, delta)) / 2.5).rounded() * 2.5
            kg = max(LoadMath.roundToPlate(tm * 0.4), kg + d)
        }
        return kg
    }

    /// How far through a session the athlete is.
    public func progress(session: Int) -> (done: Int, total: Int, fraction: Double) {
        var done = 0, total = 0
        for ex in Programme.exercises(forSession: session) {
            total += ex.setCount
            for k in 0..<ex.setCount where loggedSet(session: session, exerciseID: ex.id, setIndex: k) != nil {
                done += 1
            }
        }
        return (done, total, total > 0 ? Double(done) / Double(total) : 0)
    }

    /// The last real main-lift set logged for a lift before `session`.
    public func lastWorkingSet(before session: Int, lift: Lift) -> (kg: Double, reps: Int, feel: Feel, session: Int)? {
        var j = session - 1
        while j >= 0 {
            let items = Programme.exercises(forSession: j)
            for ex in items.reversed() where ex.kind == .main && ex.lift == lift && !ex.isBackoff {
                for k in stride(from: ex.setCount - 1, through: 0, by: -1) {
                    if case let .worked(kg, reps, feel, _) = loggedSet(session: j, exerciseID: ex.id, setIndex: k),
                       kg > 0 {
                        return (kg, reps, feel, j)
                    }
                }
            }
            j -= 1
        }
        return nil
    }
}
