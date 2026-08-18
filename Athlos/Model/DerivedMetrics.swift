//  DerivedMetrics.swift — Chassis
//  One pass over the whole log, clock-free and memoisable. Everything the app displays
//  that is not a raw entry comes from here, computed exactly once per log mutation.

import Foundation

public struct SessionRoll: Hashable, Sendable, Identifiable {
    public let index: Int
    public let week: Int
    public let letter: SessionLetter
    public let isEasy: Bool
    public let isTest: Bool
    public let isSealed: Bool
    public var prescribedMain = 0
    public var prescribedAccessory = 0
    public var prescribedHard = 0
    public var doneMain = 0
    public var doneAccessory = 0
    public var hardDone = 0
    public var tonnage: Double = 0
    /// Count of each feel, indexed by `Feel.severity`.
    public var feelCounts = [0, 0, 0, 0]
    public var missedReps = 0
    public var date: Date?
    /// nil when no readiness check was filled in.
    public var drag: Int?

    public var id: Int { index }
    public var prescribedTotal: Int { prescribedMain + prescribedAccessory }
    public var doneTotal: Int { doneMain + doneAccessory }
}

public struct WeekRoll: Hashable, Sendable, Identifiable {
    public let week: Int
    public var hardSets = 0
    public var prescribedHard = 0
    public var tonnage: Double = 0
    /// Sum of actual/target ratios, and the count behind it.
    public var targetRatioSum: Double = 0
    public var targetRatioCount = 0
    public var id: Int { week }

    public var meanTargetRatio: Double? {
        targetRatioCount >= 8 ? targetRatioSum / Double(targetRatioCount) : nil
    }
}

public struct PatternCoverage: Hashable, Sendable {
    public var done = 0
    public var prescribed = 0
    public var rate: Double { prescribed > 0 ? Double(done) / Double(prescribed) : 0 }
}

public struct LiftBlockRecord: Hashable, Sendable {
    public var sets = 0
    public var short = 0
    /// The programme's own doctrine: miss reps twice on a lift in one block → cut the max 5%.
    public var triggersCut: Bool { sets >= 5 && short >= 2 }
}

public struct TrendPoint: Hashable, Sendable {
    public let date: Date?
    public let estimated1RM: Double
    public let session: Int
}

public struct PersonalRecord: Hashable, Sendable, Identifiable {
    public let lift: Lift
    public let estimated1RM: Double
    public let session: Int
    public let date: Date?
    public var id: String { "\(lift.rawValue):\(session):\(estimated1RM)" }
}

public struct LogStats: Hashable, Sendable {
    public var sealed = 0
    public var mainSets = 0
    public var accessorySets = 0
    public var tonnage: Double = 0
    public var blocksCompleted = 0
    public var personalRecords = 0
    /// Sets logged with a zero weight or zero reps — logged, but excluded from every number.
    public var voidSets = 0
}

public struct DerivedMetrics: Sendable {
    public var sessions: [SessionRoll] = []
    public var weeks: [WeekRoll] = []
    public var patterns: [MovementPattern: PatternCoverage] = [:]
    public var blockLift: [[Lift: LiftBlockRecord]] = [[:], [:], [:]]
    public var feelSequence: [Feel] = []
    public var trend: [Lift: [TrendPoint]] = [:]
    public var bestEstimated1RM: [Lift: Double] = [:]
    public var personalRecords: [PersonalRecord] = []
    public var blockSealed = [true, true, true]
    public var stats = LogStats()

    public var xp: Int {
        let smooth = feelSequence.filter { $0 == .smooth }.count
        return 8 * stats.mainSets + 2 * smooth + 6 * stats.accessorySets
             + 40 * stats.sealed + 50 * stats.personalRecords
    }

    /// The raw quantity behind each armour slot.
    public func armourMetrics(longestWeekStreak: Int) -> [ArmourSlot: Double] {
        [.men:   Double(stats.sealed),
         .dou:   stats.tonnage,
         .tare:  Double(longestWeekStreak),
         .koteL: Double(stats.mainSets),
         .koteR: Double(stats.personalRecords),
         .sune:  Double((patterns[.squat]?.done ?? 0) + (patterns[.hinge]?.done ?? 0))]
    }

    // MARK: Coach inputs

    /// Share of grinding sets recently, and its drift. Silent below 120 logged sets.
    public var grind: (ok: Bool, share: Double, drift: Double, warn: Bool) {
        let f = feelSequence
        guard f.count >= 120 else { return (false, 0, 0, false) }
        let share: ([Feel]) -> Double = { a in
            a.isEmpty ? 0 : Double(a.filter { $0 == .grind }.count) / Double(a.count)
        }
        let recent = share(Array(f.suffix(30)))
        let base = share(Array(f.dropLast(30).suffix(90)))
        return (true, recent, recent - base, recent >= 0.25 && recent - base >= 0.15)
    }

    /// Share of prescribed sets actually finished, over the last `n` sealed sessions.
    public func completion(lastSessions n: Int = 5) -> (ok: Bool, rate: Double, warn: Bool) {
        let all = sessions.filter { $0.isSealed }
        guard all.count >= 3 else { return (false, 0, false) }
        let s = all.suffix(n)
        let done = s.reduce(0) { $0 + $1.doneTotal }
        let pres = s.reduce(0) { $0 + $1.prescribedTotal }
        guard pres > 0 else { return (false, 0, false) }
        let rate = Double(done) / Double(pres)
        return (true, rate, rate < 0.80)
    }

    /// Patterns being quietly dropped inside sessions the athlete did seal.
    public var patternGaps: [(pattern: MovementPattern, rate: Double)] {
        patterns.filter { $0.value.prescribed >= 12 && $0.value.rate < 0.70 }
            .map { ($0.key, $0.value.rate) }
            .sorted { $0.1 < $1.1 }
    }

    /// Mean drag over the last three check-ins. Silent below six.
    public var dragTrend: (ok: Bool, mean: Double, warn: Bool) {
        let d = sessions.compactMap(\.drag)
        guard d.count >= 6 else { return (false, 0, false) }
        let mean = Double(d.suffix(3).reduce(0, +)) / 3
        return (true, mean, mean >= 1.67)
    }

    /// Lifts that have missed reps twice in this session's block.
    public func missedLifts(inBlockOf session: Int) -> [Lift: LiftBlockRecord] {
        blockLift[SessionMeta(index: session).blockIndex].filter { $0.value.triggersCut }
    }

    /// How a lighter week was actually run against what was written.
    public func deloadRun(week: Int) -> (ok: Bool, ratio: Double, ranHeavy: Bool) {
        guard week >= 1, week <= weeks.count, let r = weeks[week - 1].meanTargetRatio else {
            return (false, 0, false)
        }
        return (true, r, r > 1.05)
    }

    // MARK: The one pass

    public static func compute(from log: TrainingLog) -> DerivedMetrics {
        var d = DerivedMetrics()
        d.weeks = (1...12).map { WeekRoll(week: $0) }
        var smooth = 0

        for i in 0..<totalSessions {
            let m = SessionMeta(index: i)
            let isSealed = log.isSealed(i)
            var roll = SessionRoll(index: i, week: m.week, letter: m.letter,
                                   isEasy: m.isEasy, isTest: m.isTest, isSealed: isSealed)
            var latest: Date?

            for ex in Programme.exercises(forSession: i) {
                let hard = ex.isHard
                let pat = ex.pattern
                if ex.kind == .main { roll.prescribedMain += ex.setCount }
                else { roll.prescribedAccessory += ex.setCount }
                if hard { roll.prescribedHard += ex.setCount }
                if let p = pat, hard, isSealed {
                    d.patterns[p, default: PatternCoverage()].prescribed += ex.setCount
                }

                let tm = ex.lift.flatMap { log.trainingMax($0) }
                var target: Double = 0
                if let tm, let pct = ex.percentOfTM, !ex.isTestTop {
                    target = LoadMath.roundToPlate(tm * pct / 100)
                }

                for k in 0..<ex.setCount {
                    guard let entry = log.loggedSet(session: i, exerciseID: ex.id, setIndex: k) else { continue }
                    if hard {
                        roll.hardDone += 1
                        d.weeks[m.week - 1].hardSets += 1
                        if let p = pat, isSealed { d.patterns[p, default: PatternCoverage()].done += 1 }
                    }
                    if ex.kind == .accessory {
                        roll.doneAccessory += 1
                        d.stats.accessorySets += 1
                        continue
                    }
                    roll.doneMain += 1
                    d.stats.mainSets += 1

                    guard case let .worked(kg, reps, feel, at) = entry else { continue }
                    if let at, at > (latest ?? .distantPast) { latest = at }
                    guard kg > 0, reps > 0 else { d.stats.voidSets += 1; continue }

                    roll.tonnage += kg * Double(reps)
                    d.stats.tonnage += kg * Double(reps)
                    roll.feelCounts[feel.severity] += 1
                    if feel == .smooth { smooth += 1 }
                    d.feelSequence.append(feel)

                    if let lift = ex.lift, !ex.isTestTop {
                        var rec = d.blockLift[m.blockIndex][lift] ?? LiftBlockRecord()
                        rec.sets += 1
                        if let want = ex.repTarget, reps < want { roll.missedReps += 1; rec.short += 1 }
                        d.blockLift[m.blockIndex][lift] = rec
                    }
                    if target > 0 {
                        d.weeks[m.week - 1].targetRatioSum += kg / target
                        d.weeks[m.week - 1].targetRatioCount += 1
                    }
                    guard !ex.isBackoff, let lift = ex.lift else { continue }
                    // Deload and taper weeks are deliberately submaximal: Epley on those sets
                    // is not an estimate of anything, and plotting it drew every lift as a
                    // collapse at week 4. Same rule as back-offs — they carry tonnage and
                    // hard-set credit above, but not the strength trend or a record.
                    guard !m.isEasy, !m.isTaper else { continue }

                    let e = (LoadMath.epley1RM(kg: kg, reps: reps) * 10).rounded() / 10
                    let when = at ?? log.sealed[i]
                    d.trend[lift, default: []].append(TrendPoint(date: when, estimated1RM: e, session: i))
                    let best = d.bestEstimated1RM[lift] ?? 0
                    if e > best + 0.01 {
                        if best > 0 {
                            d.personalRecords.append(
                                PersonalRecord(lift: lift, estimated1RM: e, session: i, date: when))
                        }
                        d.bestEstimated1RM[lift] = e
                    }
                }
            }

            d.weeks[m.week - 1].prescribedHard += roll.prescribedHard
            d.weeks[m.week - 1].tonnage += roll.tonnage
            roll.date = log.sealed[i] ?? latest
            if !isSealed { d.blockSealed[m.blockIndex] = false }
            if let rd = log.readiness[i], !rd.isEmpty { roll.drag = rd.drag }
            d.sessions.append(roll)
        }

        d.stats.sealed = d.sessions.filter(\.isSealed).count
        d.stats.blocksCompleted = d.blockSealed.filter { $0 }.count
        d.stats.personalRecords = d.personalRecords.count
        _ = smooth   // folded into `xp` via feelSequence
        return d
    }
}

// MARK: - The clock-dependent read

/// Everything that needs "now". Deliberately NOT memoised with the rest.
public struct LoadRead: Sendable {
    public var datedSessions = 0
    public var acute = 0                 // sessions in the last 7 days
    public var chronic: Double = 0       // 28-day average week
    public var ratio: Double?            // acute:chronic, nil until there is enough history
    public var excess: Double?
    public var band: Band?
    public var last7 = 0
    public var last28 = 0
    public var daysSinceLast: Int?
    public var weekStreak = 0
    public var longestWeekStreak = 0
    public var atRisk = true             // no session logged in the current week
    public var sessionsPerDay: Double?
    public var projectedFinish: Date?

    public enum Band: String, Sendable { case spiking, climbing, steady, easing }

    public static func compute(_ d: DerivedMetrics, now: Date = Date(),
                               calendar: Calendar = .current) -> LoadRead {
        var out = LoadRead()
        let dated = d.sessions.compactMap { $0.date }.sorted()
        guard let first = dated.first, let last = dated.last else { return out }

        let day: TimeInterval = 86_400
        func within(_ date: Date, days: Double) -> Bool {
            let delta = now.timeIntervalSince(date)
            return delta >= 0 && delta <= days * day
        }
        let w7 = dated.filter { within($0, days: 7) }
        let w28 = dated.filter { within($0, days: 28) }
        let span = now.timeIntervalSince(first) / day

        out.datedSessions = dated.count
        out.acute = w7.count
        out.chronic = Double(w28.count) / 4
        out.last7 = w7.count
        out.last28 = w28.count
        if span >= 28, w28.count >= 6, out.chronic > 0 {
            let ratio = Double(out.acute) / out.chronic
            out.ratio = ratio
            out.excess = Double(out.acute) - out.chronic
            let excess = out.excess ?? 0
            out.band = (ratio >= 1.50 && excess >= 2) ? .spiking
                     : (ratio >= 1.30 && excess >= 1) ? .climbing
                     : ratio < 0.80 ? .easing : .steady
        }
        // A clock-skewed device can date a session in the future. "-3 days ago" is not a sentence.
        out.daysSinceLast = max(0, Int(now.timeIntervalSince(last) / day))

        // Streaks run on local weeks, compared by their start date.
        var weekStarts = Set<Date>()
        for date in dated {
            if let w = calendar.dateInterval(of: .weekOfYear, for: date)?.start { weekStarts.insert(w) }
        }
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start
        out.atRisk = thisWeek.map { !weekStarts.contains($0) } ?? true

        if let thisWeek {
            var cursor = weekStarts.contains(thisWeek)
                ? thisWeek
                : calendar.date(byAdding: .weekOfYear, value: -1, to: thisWeek)
            while let c = cursor, weekStarts.contains(c) {
                out.weekStreak += 1
                cursor = calendar.date(byAdding: .weekOfYear, value: -1, to: c)
            }
        }
        var best = 0, run = 0
        var previous: Date?
        for w in weekStarts.sorted() {
            if let p = previous, calendar.date(byAdding: .weekOfYear, value: 1, to: p) == w { run += 1 }
            else { run = 1 }
            previous = w
            best = max(best, run)
        }
        out.longestWeekStreak = best

        if w28.count >= 6, span >= 14 {
            let pace = Double(w28.count) / 28
            out.sessionsPerDay = pace
            let left = totalSessions - d.stats.sealed
            if left > 0, pace > 0 {
                out.projectedFinish = now.addingTimeInterval(Double(left) / pace * day)
            }
        }
        return out
    }
}
