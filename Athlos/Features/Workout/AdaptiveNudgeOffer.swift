//  AdaptiveNudgeOffer.swift — Chassis · Features/Workout
//
//  The bridge between `AdaptiveEngine.nextSetNudge` (Model) and the logging loop.
//  It computes nothing about training. It reads the store, hands the engine its inputs,
//  and packages the answer together with the counted inputs that produced it so the card
//  can show its working.
//
//  Everything here is ephemeral. Nothing is written to `TrainingLog`; no training max moves;
//  the frozen `CoachRead` is untouched. An offer that is dismissed leaves no trace at all.
//
//  Call `offer(...)` from the FEEL handler, not the log handler. A set is logged first and
//  rated a moment later, so at log time `feel` is still the `.solid` placeholder and the rule
//  would be reading a rating the athlete never gave.

import Foundation

/// One counted input behind an offer. Both halves are plain text, both measured.
struct AdaptiveFact: Identifiable, Equatable {
    let label: String
    let value: String
    var id: String { label }

    init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }
}

/// A within-session load change waiting for an answer.
struct AdaptiveNudgeOffer: Identifiable, Equatable {

    let exerciseID: String
    /// The weight the remaining sets are written at.
    let fromKg: Double
    /// The weight being offered. Always on the plate grid, always within 2.5 kg of `fromKg`.
    let toKg: Double
    /// 1-based number of the first set this would change.
    let firstSetNumber: Int
    /// 0-based indices of every remaining unlogged set of this exercise.
    let setIndices: [Int]
    /// One plain sentence, written by the engine.
    let reason: String
    /// The complete input behind the offer.
    let facts: [AdaptiveFact]
    /// Where the rule comes from, and how strong that evidence actually is.
    let basis: String

    var id: String { exerciseID }
    var isIncrease: Bool { toKg > fromKg }

    static let basisLine = """
        Adjusting the next set from the set you just did is the one autoregulation rule with \
        trial support behind it — Mann 2010, and the 2025 network meta-analysis by Huang. Both \
        are small studies. Graded moderate, so the step is small too: 2.5 kg, today only.
        """
}

@MainActor
enum AdaptiveNudgeReader {

    /// The offer for this exercise after a set was rated, or nil. Silence is the default.
    ///
    /// `answered` holds the exercise IDs already offered a change this session — applied and
    /// dismissed both count, so the athlete is asked once per exercise and then left alone.
    static func offer(session: Int,
                      exercise: Exercise,
                      setIndex: Int,
                      store: AppStore,
                      answered: Set<String>) -> AdaptiveNudgeOffer? {

        guard case let .worked(kg, reps, feel, _)? = store.loggedSet(session: session, exercise: exercise, index: setIndex),
              let prescribedKg = store.targetKg(session: session, exercise: exercise),
              let target = exercise.repTarget
        else { return nil }

        // A lighter week and the test week exist to hold load. Only the back-off half of the
        // rule may speak on those, and it is the engine's up-branch we suppress, never its down.
        let meta = SessionMeta(index: session)
        let holdsLoad = meta.isEasy || meta.isTest

        guard let nudge = AdaptiveEngine.nextSetNudge(
            exercise: exercise, setIndex: setIndex,
            kg: kg, reps: reps, feel: feel,
            prescribedKg: prescribedKg,
            alreadyOffered: answered.contains(exercise.id))
        else { return nil }

        guard !(holdsLoad && nudge.delta > 0) else { return nil }

        let remaining = (0..<exercise.setCount).filter {
            store.loggedSet(session: session, exercise: exercise, index: $0) == nil
        }
        guard let first = remaining.first, let last = remaining.last else { return nil }

        let rule = nudge.delta > 0
            ? "two or more reps past target, and it felt smooth"
            : "short of target, and it felt like a grind"
        let span = first == last ? "set \(first + 1)" : "sets \(first + 1)–\(last + 1)"

        let facts: [AdaptiveFact] = [
            AdaptiveFact("that set", "\(LoadMath.trim(kg)) kg × \(reps) · \(feel.label)"),
            AdaptiveFact("written", "\(LoadMath.trim(prescribedKg)) kg × \(target)"),
            AdaptiveFact("rule", rule),
            AdaptiveFact("limit", "2.5 kg either side of the written weight"),
            AdaptiveFact("applies to", "\(span), today only"),
            AdaptiveFact("training max", "unchanged")
        ]

        return AdaptiveNudgeOffer(
            exerciseID: exercise.id,
            fromKg: prescribedKg,
            toKg: nudge.suggestedKg,
            firstSetNumber: first + 1,
            setIndices: remaining,
            reason: nudge.reason,
            facts: facts,
            basis: AdaptiveNudgeOffer.basisLine)
    }
}
