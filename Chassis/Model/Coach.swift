//  Coach.swift — Chassis
//  The sensei. Reads the log, says one thing, and is conservative by construction.
//  Fully offline: there is no network in this app, and no path here that needs one.

import Foundation

public enum Readiness: String, Codable, Sendable, CaseIterable { case green, amber, red }

public struct LiftAdvice: Codable, Hashable, Sendable {
    /// Always a multiple of 2.5, never below -7.5, never above the lift's ceiling.
    public var delta: Double
    public var note: String
    public init(delta: Double, note: String) {
        self.delta = LoadMath.snapDelta(delta)
        self.note = note
    }
}

/// The coach's read for one session. Persisted so the numbers on Train never move
/// under the athlete's hands mid-session.
public struct CoachRead: Codable, Hashable, Sendable {
    public var readiness: Readiness
    public var summary: String
    public var lifts: [Lift: LiftAdvice]
    public var source: String
    public var madeAt: Date

    public init(readiness: Readiness, summary: String, lifts: [Lift: LiftAdvice],
                source: String = "load read", madeAt: Date = Date()) {
        self.readiness = readiness
        self.summary = summary
        self.lifts = lifts
        self.source = source
        self.madeAt = madeAt
    }
}

/// One line, or nothing. Silence is the default.
public struct Verdict: Hashable, Sendable {
    public enum Tone: String, Sendable { case warn, note }
    public let tone: Tone
    public let text: String
}

public enum Coach {

    private static func pct(_ x: Double) -> Int { Int((x * 100).rounded()) }

    /// Session-wide gates. First match wins, and each one caps every delta at zero.
    private enum Gate: String {
        case test, deload, layoff, spike, grind
        var note: String {
            switch self {
            case .test:   return "Test week. No adjustment — find the triple."
            case .deload: return "Lighter week. Same load, fewer sets."
            case .layoff: return "Coming back in. Hold what you had."
            case .spike:  return "Volume is already up. Hold this one."
            case .grind:  return "Bar speed is off lately. Hold this one."
            }
        }
    }

    /// The single line shown above the session, or nothing at all.
    public static func verdict(session: Int, derived d: DerivedMetrics, load n: LoadRead) -> Verdict? {
        let m = SessionMeta(index: session)

        if let days = n.daysSinceLast, days >= 10 {
            return Verdict(tone: .warn, text: "It has been \(days) days. Pick up where you left off and keep the first session light.")
        }
        if n.band == .spiking {
            return Verdict(tone: .warn, text: "\(n.last7) sessions in the last seven days, \(n.last28) in the last four weeks. Run what is written and add nothing.")
        }
        if m.isEasy, let prev = [4, 8].filter({ $0 < m.week }).last {
            let run = d.deloadRun(week: prev)
            if run.ok, run.ranHeavy {
                return Verdict(tone: .warn, text: "Your last lighter week ran \(pct(run.ratio - 1))% over the written weights. Take this one as written.")
            }
        }
        let g = d.grind, drag = d.dragTrend
        if n.band == .climbing && (g.warn || drag.warn) {
            let cause = g.warn ? "more sets are grinding" : "you keep starting flat"
            return Verdict(tone: .warn, text: "You are training more often than usual and \(cause). Hold the loads this week.")
        }
        if g.warn {
            return Verdict(tone: .warn, text: "\(pct(g.share))% of your recent sets are grinding, up from \(pct(g.share - g.drift))%. Hold the loads.")
        }
        if let gap = d.patternGaps.first {
            return Verdict(tone: .note, text: "You have logged \(pct(gap.rate))% of \(gap.pattern.coachNoun) in the sessions you sealed. It counts or it comes out of the program.")
        }
        let c = d.completion()
        if c.warn {
            return Verdict(tone: .note, text: "You are finishing \(pct(c.rate))% of the sets in the sessions you turn up for.")
        }
        return nil
    }

    /// The main lifts this session actually prescribes, in order, deduplicated.
    public static func mainLifts(forSession session: Int) -> [Lift] {
        var out: [Lift] = []
        for ex in Programme.exercises(forSession: session)
        where ex.kind == .main && !ex.isBackoff {
            if let l = ex.lift, !out.contains(l) { out.append(l) }
        }
        return out
    }

    /// The offline read. Deterministic, auditable, and never optimistic.
    public static func read(session: Int, log: TrainingLog,
                            derived d: DerivedMetrics, load n: LoadRead) -> CoachRead {
        let m = SessionMeta(index: session)
        let check = log.readiness[session] ?? ReadinessCheck()
        let drag = check.drag
        let g = d.grind
        let missed = d.missedLifts(inBlockOf: session)
        let lifts = mainLifts(forSession: session)

        var gate: Gate?
        if m.isTest { gate = .test }
        else if m.isEasy { gate = .deload }
        else if let days = n.daysSinceLast, days >= 10 { gate = .layoff }
        else if n.band == .spiking { gate = .spike }
        else if g.warn { gate = .grind }
        let cap: Double = gate == nil ? .greatestFiniteMagnitude : 0

        var advice: [Lift: LiftAdvice] = [:]
        var anyHistory = false
        var grinds = 0

        for lift in lifts {
            let history = recentSets(lift: lift, before: session, log: log)
            guard !history.isEmpty else {
                advice[lift] = LiftAdvice(delta: 0, note: "No history for this lift yet — run the prescription and I will read it next time.")
                continue
            }
            anyHistory = true
            let grindCount = history.filter { $0.feel == .grind }.count
            let smoothCount = history.filter { $0.feel == .smooth }.count
            grinds += grindCount

            if missed[lift] != nil {
                advice[lift] = LiftAdvice(delta: 0, note: "Missed reps twice this block. Cut this max 5%.")
                continue
            }
            var delta: Double = 0
            var note = "Hold the load and clean up the reps."
            // Estimated-1RM trend across the recent sets (Epley). This was previously discarded:
            // recentSets kept only feel/short, so the coach could not see the max sliding.
            let e1 = history.map { LoadMath.epley1RM(kg: $0.kg, reps: $0.reps) }
            let half = max(1, e1.count / 2)
            let recentE1 = e1.prefix(half).reduce(0, +) / Double(half)          // most recent first
            let olderE1  = e1.dropFirst(half).isEmpty ? recentE1
                         : e1.dropFirst(half).reduce(0, +) / Double(e1.count - half)
            let e1Falling = e1.count >= 4 && recentE1 < olderE1 * 0.97           // >3% slide
            if grindCount == 0, smoothCount >= Int((Double(history.count) / 2).rounded(.up)), drag == 0 {
                if e1Falling {
                    delta = 0
                    note = "Felt fine, but the estimated max is sliding — hold and let it come back."
                } else {
                    delta = lift.coachCeiling
                    note = "Moved well last time — nudge it up."
                }
            } else if grindCount >= 2 || drag >= 2 {
                delta = -2.5
                note = drag >= 2 ? "You came in flat — take the edge off, keep the volume."
                                 : "Too many grinders — back off and rebuild bar speed."
            }
            if gate == .layoff, let days = n.daysSinceLast, days >= 21, let tm = log.trainingMax(lift) {
                let back = LoadMath.snapDelta(-0.05 * tm)
                if back < delta {
                    delta = back
                    note = "Three weeks off. Start this lift lighter and build back."
                }
            }
            if delta > cap {
                delta = cap
                note = gate?.note ?? note
            }
            advice[lift] = LiftAdvice(delta: delta, note: note)
        }

        let readiness: Readiness =
            (grinds >= 3 || drag >= 2 || gate == .spike || gate == .layoff) ? .red
          : (grinds >= 1 || drag == 1 || gate == .grind) ? .amber
          : .green

        let summary: String
        if let v = verdict(session: session, derived: d, load: n) {
            summary = v.text
        } else if gate == .deload {
            summary = "Lighter week. Loads hold where they are — that is the point of it."
        } else if gate == .test {
            summary = "Test week. Find the triple, do not chase a number."
        } else if !anyHistory {
            summary = "Nothing logged for these lifts yet — run it as written."
        } else {
            switch readiness {
            case .green: summary = "Bar speed looks good and you came in fresh. Pressing on."
            case .amber: summary = "Mixed signals. Mostly holding, small moves only."
            case .red:   summary = "Fatigue is showing. Load comes back, volume stays — this week is for turning up, not for records."
            }
        }
        return CoachRead(readiness: readiness, summary: summary, lifts: advice)
    }

    /// Up to eight real sets for a lift, most recent first, looking back fifteen sessions.
    static func recentSets(lift: Lift, before session: Int,
                           log: TrainingLog) -> [(feel: Feel, short: Bool, kg: Double, reps: Int)] {
        var out: [(feel: Feel, short: Bool, kg: Double, reps: Int)] = []
        var j = session - 1
        while j >= 0 && j > session - 16 && out.count < 8 {
            for ex in Programme.exercises(forSession: j)
            where ex.kind == .main && ex.lift == lift && !ex.isBackoff {
                for k in stride(from: ex.setCount - 1, through: 0, by: -1) {
                    guard out.count < 8 else { break }
                    if case let .worked(kg, reps, feel, _) = log.loggedSet(session: j, exerciseID: ex.id, setIndex: k),
                       kg > 0 {
                        out.append((feel, ex.repTarget.map { reps < $0 } ?? false, kg, reps))
                    }
                }
            }
            j -= 1
        }
        return out
    }
}
