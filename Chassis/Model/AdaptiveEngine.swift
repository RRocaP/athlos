//  AdaptiveEngine.swift — Chassis
//  Autoregulation on data the app already measures. Pure, deterministic, offline.
//
//  Scope is set by scratchpad/adapt/evidence.md. Only rules graded MODERATE or better
//  are implemented here, and every rule carries its citation inline.
//
//  BUILT:
//   1. e1RM-anchored between-session progression  — MODERATE (Mann 2010 JSCR 24(7):1718–1723;
//      Huang 2025 J Exerc Sci Fit 23(4):360–369 network meta-analysis).
//   2. Within-session next-set adjustment (mini-APRE) — MODERATE (Mann 2010; RIR-load literature).
//   3. An auditable record of the counted inputs behind every number (integrity, not a claim).
//
//  DELIBERATELY NOT BUILT (evidence graded WEAK or NONE — see evidence.md §3–§7):
//   camera/CoreMotion bar velocity; velocity-loss volume caps; load–velocity 1RM;
//   HRV-driven load; ACWR or any injury-risk score; fitted fitness-fatigue curves;
//   any LLM that produces or adjusts a number; a 0–10 RPE slider replacing `feel`.
//
//  Two invariants hold for every value this file returns:
//   - No number is displayed that the athlete did not lift. e1RM is an internal trend
//     signal only and is never surfaced as a kg figure (evidence.md DO NOT BUILD §9).
//   - Every delta passes through `LoadMath.snapDelta` and the lift's `coachCeiling`,
//     so the existing risk envelope (+2.5 bench/press, +5 squat/front/dead, floor −7.5,
//     2.5 kg grid) is unchanged.

import Foundation

// MARK: - One measured set

/// A real logged working set, with everything the engine is allowed to reason about.
public struct AdaptiveSet: Hashable, Sendable {
    public let session: Int
    public let kg: Double
    public let reps: Int
    /// nil when the prescription's rep spec is prose rather than a count.
    public let target: Int?
    public let feel: Feel

    public init(session: Int, kg: Double, reps: Int, target: Int?, feel: Feel) {
        self.session = session
        self.kg = kg
        self.reps = reps
        self.target = target
        self.feel = feel
    }

    /// Epley. Internal trend signal only — never rendered as kg.
    public var e1RM: Double { LoadMath.epley1RM(kg: kg, reps: reps) }

    public var isShort: Bool { target.map { reps < $0 } ?? false }
}

// MARK: - What the advice was computed from

/// Every counted input behind one recommendation, so the "why" panel is exactly true.
/// Deterministic output means this record can never disagree with the delta.
public struct AdaptiveInputs: Codable, Hashable, Sendable {
    public var setsCounted: Int
    public var priorSetsCounted: Int
    public var grinders: Int
    public var smooths: Int
    public var shortSets: Int
    public var drag: Int
    /// Change in best e1RM, recent window vs the window before it, as a fraction.
    /// nil when there is not enough history on both sides to compare.
    public var trend: Double?
    /// True when a session-wide gate held the delta down.
    public var gated: Bool

    public init(setsCounted: Int = 0, priorSetsCounted: Int = 0, grinders: Int = 0,
                smooths: Int = 0, shortSets: Int = 0, drag: Int = 0,
                trend: Double? = nil, gated: Bool = false) {
        self.setsCounted = setsCounted
        self.priorSetsCounted = priorSetsCounted
        self.grinders = grinders
        self.smooths = smooths
        self.shortSets = shortSets
        self.drag = drag
        self.trend = trend
        self.gated = gated
    }

    /// Plain counted facts, in the athlete's language. No modelled quantity appears here.
    public var lines: [String] {
        var out: [String] = []
        out.append(setsCounted == 0
                   ? "No sets logged for this lift yet"
                   : "\(setsCounted) recent \(setsCounted == 1 ? "set" : "sets") counted")
        if setsCounted > 0 {
            out.append("\(grinders) graded grind, \(smooths) graded smooth")
            if shortSets > 0 { out.append("\(shortSets) finished short of target") }
        }
        if let t = trend, priorSetsCounted > 0 {
            let pct = Int((abs(t) * 100).rounded())
            out.append(t >= 0
                       ? "Best set is \(pct)% stronger than the block before"
                       : "Best set is \(pct)% weaker than the block before")
        }
        out.append("Readiness drag \(drag) of 3")
        if gated { out.append("Session gate held the increase at zero") }
        return out
    }
}

/// One lift's recommendation: a capped delta, one human line, and the receipts.
public struct AdaptiveAdvice: Codable, Hashable, Sendable {
    public var delta: Double
    public var reason: String
    public var inputs: AdaptiveInputs

    public init(delta: Double, reason: String, inputs: AdaptiveInputs) {
        self.delta = LoadMath.snapDelta(delta)
        self.reason = reason
        self.inputs = inputs
    }
}

/// A within-session offer. Never imposed, never edits the training max.
public struct AdaptiveNudge: Hashable, Sendable {
    public var delta: Double
    public var suggestedKg: Double
    public var reason: String

    public init(delta: Double, fromKg: Double, reason: String) {
        let d = LoadMath.snapDelta(delta)
        self.delta = d
        self.suggestedKg = max(LoadMath.roundToPlate(barWeightKg), LoadMath.roundToPlate(fromKg + d))
        self.reason = reason
    }
}

// MARK: - Engine

public enum AdaptiveEngine {

    /// Sets per comparison window. Eight is the existing coach window, and aggregating
    /// several sets is required because a single self-rated effort carries ±1–2 reps of
    /// error in trained lifters and ±4–5 in novices (Halperin 2022 Sports Med; Hackett 2012/2017).
    public static let window = 8

    /// How far back to look for those sets. Two windows need more history than one.
    public static let lookbackSessions = 30

    /// A recent best must clear the prior best by this much before it counts as progress.
    /// Kept above the noise floor of a self-rated working set rather than at zero.
    static let riseThreshold = 0.02

    /// A measured drop this large, seen across enough sets, buys a step down.
    static let dropThreshold = 0.03

    /// Real main-lift working sets for a lift, most recent first.
    /// Backoff sets are excluded: their load is prescribed off a different percentage.
    public static func workingSets(lift: Lift, before session: Int, log: TrainingLog,
                                   limit: Int = window * 2) -> [AdaptiveSet] {
        var out: [AdaptiveSet] = []
        var j = session - 1
        while j >= 0 && j > session - lookbackSessions && out.count < limit {
            for ex in Programme.exercises(forSession: j)
            where ex.kind == .main && ex.lift == lift && !ex.isBackoff {
                for k in stride(from: ex.setCount - 1, through: 0, by: -1) {
                    guard out.count < limit else { break }
                    if case let .worked(kg, reps, feel, _) = log.loggedSet(session: j, exerciseID: ex.id, setIndex: k),
                       kg > 0, reps > 0 {
                        out.append(AdaptiveSet(session: j, kg: kg, reps: reps,
                                               target: ex.repTarget, feel: feel))
                    }
                }
            }
            j -= 1
        }
        return out
    }

    /// Best e1RM in the recent window against the best in the window before it.
    /// nil unless both windows hold at least three sets — two points is not a trend.
    public static func trend(recent: [AdaptiveSet], prior: [AdaptiveSet]) -> Double? {
        guard recent.count >= 3, prior.count >= 3,
              let r = recent.map(\.e1RM).max(),
              let p = prior.map(\.e1RM).max(), p > 0 else { return nil }
        return r / p - 1
    }

    /// The between-session load recommendation for one lift.
    ///
    /// `cap` is the session-wide ceiling the caller has already decided on (0 during a
    /// gated week — test, deload, layoff, volume spike, grind). This function never
    /// widens it, and never exceeds `lift.coachCeiling` in any case.
    ///
    /// Order of reasoning, per evidence.md BUILD §1: measured performance first, self-rated
    /// effort second. The performance signal is what has APRE support (Mann 2010); `feel`
    /// is a coarse RIR proxy and only ever picks a direction and one small step.
    public static func advice(lift: Lift, before session: Int, log: TrainingLog,
                              drag: Int, missedInBlock: Bool = false,
                              cap: Double = .greatestFiniteMagnitude) -> AdaptiveAdvice {
        let all = workingSets(lift: lift, before: session, log: log)
        let recent = Array(all.prefix(window))
        let prior = Array(all.dropFirst(window))
        let t = trend(recent: recent, prior: prior)

        var inputs = AdaptiveInputs(
            setsCounted: recent.count,
            priorSetsCounted: prior.count,
            grinders: recent.filter { $0.feel == .grind }.count,
            smooths: recent.filter { $0.feel == .smooth }.count,
            shortSets: recent.filter(\.isShort).count,
            drag: max(0, drag),
            trend: t
        )

        // No history: say so and change nothing. Degrading to the written prescription
        // is always the honest fallback.
        guard !recent.isEmpty else {
            inputs.gated = cap <= 0
            return AdaptiveAdvice(delta: 0,
                                  reason: "No history for this lift yet — run the prescription and I will read it next time.",
                                  inputs: inputs)
        }

        // The block-level miss rule already in the app outranks everything below it.
        if missedInBlock {
            inputs.gated = cap <= 0
            return AdaptiveAdvice(delta: 0, reason: "Missed reps twice this block. Cut this max 5%.",
                                  inputs: inputs)
        }

        var delta: Double = 0
        var reason = "Hold the load and clean up the reps."

        // ── Measured signal (Mann 2010 APRE mechanism; Huang 2025 NMA) ──────────────
        if let t, t >= riseThreshold, inputs.grinders == 0, inputs.drag == 0 {
            delta = lift.coachCeiling
            reason = "Your best set has beaten the block before it and nothing is grinding — take the step."
        } else if let t, t <= -dropThreshold, recent.count >= 3 {
            delta = -2.5
            reason = "Your best set has come down against the block before it. Back off and rebuild it."
        }
        // ── Self-rated effort, coarse by design (Halperin 2022; Zourdos 2016) ───────
        else if inputs.grinders >= 2 || inputs.drag >= 2 {
            delta = -2.5
            reason = inputs.drag >= 2
                ? "You came in flat — take the edge off, keep the volume."
                : "Too many grinders — back off and rebuild bar speed."
        } else if inputs.grinders == 0, inputs.drag == 0,
                  inputs.smooths >= Int((Double(recent.count) / 2).rounded(.up)) {
            delta = lift.coachCeiling
            reason = "Moved well last time — nudge it up."
        }

        // Hard envelope. Nothing above may widen it.
        delta = min(delta, lift.coachCeiling)
        if delta > cap {
            delta = cap
            inputs.gated = true
        }
        return AdaptiveAdvice(delta: delta, reason: reason, inputs: inputs)
    }

    // MARK: Within-session (mini-APRE)

    /// The next set's load, offered after a set is logged.
    ///
    /// APRE's actual mechanism is within the session: what you just did sets what comes
    /// next (Mann 2010 JSCR 24(7):1718–1723). This is the conservative form of it — one
    /// offer per exercise per session, at most ±2.5 kg from the prescribed weight, never
    /// a set taken to failure, and it never touches the training max.
    ///
    /// Returns nil in every case where the app has nothing it actually measured to say.
    public static func nextSetNudge(exercise: Exercise, setIndex: Int,
                                    kg: Double, reps: Int, feel: Feel,
                                    prescribedKg: Double,
                                    alreadyOffered: Bool) -> AdaptiveNudge? {
        guard !alreadyOffered,
              exercise.kind == .main, !exercise.isBackoff, !exercise.isTestTop,
              setIndex + 1 < exercise.setCount,
              let target = exercise.repTarget,
              kg > 0, reps > 0, prescribedKg > 0 else { return nil }

        // Up only from the opening set, and only on a clear beat: two reps clear of
        // target and graded smooth. RIR error shrinks near failure and in low-rep sets,
        // so a two-rep overshoot is the smallest margin worth acting on (Halperin 2022).
        if setIndex == 0, reps >= target + 2, feel == .smooth {
            var n = AdaptiveNudge(delta: 2.5, fromKg: prescribedKg, reason: "")
            n.reason = "\(reps) reps at \(LoadMath.trim(kg)) and it moved smooth. Next set at \(LoadMath.trim(n.suggestedKg))?"
            return n.suggestedKg == LoadMath.roundToPlate(prescribedKg) ? nil : n
        }
        // Down from any set that came up short and ground out.
        if reps < target, feel == .grind {
            var n = AdaptiveNudge(delta: -2.5, fromKg: prescribedKg, reason: "")
            n.reason = "\(reps) of \(target) and it ground. Next set at \(LoadMath.trim(n.suggestedKg))?"
            return n.suggestedKg == LoadMath.roundToPlate(prescribedKg) ? nil : n
        }
        return nil
    }
}
