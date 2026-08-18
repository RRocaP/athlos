//  Programme.swift — Chassis
//  The 12-week / 60-session programme, ported verbatim from the web build.
//  This file is DATA. Nothing here reads state, and nothing here is user-editable.

import Foundation

// MARK: - Prescription specs

/// Four numbers, one per week in the block. `.constant` expands to four identical weeks.
public struct WeeklyInts: Sendable, Hashable, ExpressibleByArrayLiteral, ExpressibleByIntegerLiteral {
    public let values: [Int]
    public init(arrayLiteral elements: Int...) {
        precondition(elements.count == 4, "a weekly spec has four weeks")
        values = elements
    }
    public init(integerLiteral value: Int) { values = [value, value, value, value] }
    public subscript(weekInBlock: Int) -> Int { values[min(3, max(0, weekInBlock))] }
}

public struct WeeklyDoubles: Sendable, Hashable, ExpressibleByArrayLiteral {
    public let values: [Double]
    public init(arrayLiteral elements: Double...) {
        precondition(elements.count == 4, "a weekly spec has four weeks")
        values = elements
    }
    public subscript(weekInBlock: Int) -> Double { values[min(3, max(0, weekInBlock))] }
}

public struct BackoffSpec: Sendable, Hashable {
    public let sets: WeeklyInts
    public let reps: WeeklyInts
    public let percent: WeeklyDoubles
}

/// One main lift inside one session letter, for one block.
public struct MainSpec: Sendable, Hashable {
    public let lift: Lift
    public let sets: WeeklyInts
    public let reps: WeeklyInts
    public let percent: WeeklyDoubles
    public let tag: String?
    /// Week 12 replaces this lift's prescription with a single top triple.
    public let isTestLift: Bool
    public let backoff: BackoffSpec?

    public init(_ lift: Lift, sets: WeeklyInts, reps: WeeklyInts, percent: WeeklyDoubles,
                tag: String? = nil, isTestLift: Bool = false, backoff: BackoffSpec? = nil) {
        self.lift = lift; self.sets = sets; self.reps = reps; self.percent = percent
        self.tag = tag; self.isTestLift = isTestLift; self.backoff = backoff
    }
}

public struct Accessory: Sendable, Hashable {
    public let name: String
    public let setsByBlock: [Int]      // 3 entries
    public let repText: String
    public let pattern: MovementPattern?
    public let cue: String
    public let substitution: String
}

public struct Block: Sendable, Hashable, Identifiable {
    public let name: String
    public let tag: String
    /// Index of the lighter week inside the block (0-based). Always 3 in this programme.
    public let easyWeekInBlock: Int
    /// Index of the taper week inside the block (0-based), or nil. Volume falls, the bar does
    /// not: Pritchard et al. 2015 (Strength Cond J 37:72–83), Travis et al. 2020 (Sports 8:125).
    /// Only the final block declares one — a taper into the week-12 test.
    public let taperWeekInBlock: Int?
    public let note: String
    public let main: [SessionLetter: [MainSpec]]
    public var id: String { name }
}

/// One piece of energy-system work attached to a session. Deliberately not an `Exercise`:
/// conditioning is logged beside the session, never inside it, so it can reach neither the
/// tonnage, the pattern coverage, nor the coach's fatigue read.
public struct ConditioningItem: Sendable, Hashable, Identifiable {
    /// `afterSession` runs the same trip, six hours later if the day allows.
    /// `restDay` runs on the empty day that follows this session.
    public enum When: String, Sendable { case afterSession, restDay }

    public let id: String              // "c0", "c1" — the log key
    public let name: String
    public let when: When
    public let detail: String
    public let anchor: String
    public let targetMinutes: Double

    public var whenLabel: String {
        switch when {
        case .afterSession: return "After this session"
        case .restDay:      return "The day after this one"
        }
    }
}

public struct SessionTemplate: Sendable, Hashable, Identifiable {
    public let letter: SessionLetter
    public let name: String
    public let tagline: String
    public let duration: String
    public let meta: String
    public let placement: String
    public let accessories: [Accessory]
    public var id: String { letter.rawValue }
}

// MARK: - Programme data

public enum Programme {

    public static let blocks: [Block] = [
        Block(
            name: "Build", tag: "Accumulation", easyWeekInBlock: 3, taperWeekInBlock: nil,
            note: "Three weeks to groove the patterns and bank volume before it turns heavy. The first week should feel almost too light — let it. This block earns its keep by leaving you fresh for the next one.",
            main: [
                .a: [MainSpec(.squat, sets: [5, 5, 5, 3], reps: 5, percent: [72, 75, 78, 65]),
                     MainSpec(.bench, sets: [5, 5, 5, 3], reps: 5, percent: [72, 75, 78, 65])],
                .b: [MainSpec(.front, sets: [5, 5, 5, 3], reps: 3, percent: [60, 62, 65, 55], tag: "speed"),
                     MainSpec(.press, sets: [5, 5, 5, 3], reps: 5, percent: [70, 72, 75, 62])],
                .c: [MainSpec(.dead,  sets: [4, 4, 4, 3], reps: 5, percent: [70, 72, 75, 62])],
                .d: [MainSpec(.squat, sets: [3, 3, 3, 2], reps: 3, percent: [80, 82, 85, 70]),
                     MainSpec(.bench, sets: [5, 5, 5, 3], reps: 3, percent: [80, 82, 85, 70])],
                .e: [MainSpec(.front, sets: [4, 4, 4, 3], reps: 6, percent: [65, 67, 70, 58]),
                     MainSpec(.press, sets: [4, 4, 4, 3], reps: 8, percent: [62, 64, 66, 55])]
            ]),
        Block(
            name: "Volume", tag: "High volume", easyWeekInBlock: 3, taperWeekInBlock: nil,
            note: "The most total work in the cycle — an extra set on the heavy sessions and higher percentages on top. This block builds the engine, so sleep and food do half the job. If something has to give, give up an accessory, not the main sets.",
            main: [
                .a: [MainSpec(.squat, sets: [6, 6, 6, 3], reps: 5, percent: [75, 77, 80, 65]),
                     MainSpec(.bench, sets: [6, 6, 6, 3], reps: 5, percent: [75, 77, 80, 65])],
                // Week 8 sheds sets as well as percentage. The deload after the heaviest block
                // must be at least as deep as the one after the lightest.
                .b: [MainSpec(.front, sets: [5, 5, 5, 3], reps: 3, percent: [62, 65, 67, 55], tag: "speed"),
                     MainSpec(.press, sets: [5, 5, 5, 3], reps: 5, percent: [72, 75, 77, 62])],
                .c: [MainSpec(.dead,  sets: [5, 5, 5, 3], reps: 5, percent: [72, 75, 77, 62])],
                .d: [MainSpec(.squat, sets: [4, 4, 4, 2], reps: 3, percent: [82, 85, 87, 70]),
                     MainSpec(.bench, sets: [5, 5, 5, 3], reps: 3, percent: [82, 85, 87, 70])],
                .e: [MainSpec(.front, sets: [4, 4, 4, 3], reps: 6, percent: [67, 70, 72, 58]),
                     MainSpec(.press, sets: [4, 4, 4, 3], reps: 8, percent: [64, 66, 68, 55])]
            ]),
        Block(
            name: "Sharpen", tag: "Intensity", easyWeekInBlock: 3, taperWeekInBlock: 2,
            note: "Sets come down, the bar goes up — triples on the heavy days and one hard top set over back-off work. Week 11 is the taper: half the sets, none of the weight given back. You do not test off the heaviest week of the cycle.",
            main: [
                // Week 11 (index 2) is the taper. Sets fall ~60%, every top percentage is kept.
                .a: [MainSpec(.squat, sets: [5, 5, 2, 0], reps: 3, percent: [82, 85, 87, 0], isTestLift: true),
                     MainSpec(.bench, sets: [5, 5, 2, 0], reps: 3, percent: [82, 85, 87, 0], isTestLift: true)],
                .b: [MainSpec(.front, sets: [4, 4, 2, 4], reps: 3, percent: [65, 67, 70, 55], tag: "speed"),
                     MainSpec(.press, sets: [5, 5, 2, 0], reps: 3, percent: [80, 82, 85, 0], isTestLift: true)],
                .c: [MainSpec(.dead,  sets: [4, 4, 2, 0], reps: 3, percent: [80, 82, 85, 0], isTestLift: true)],
                .d: [MainSpec(.squat, sets: [1, 1, 1, 2], reps: [3, 3, 3, 5], percent: [90, 92, 95, 60],
                              backoff: BackoffSpec(sets: [3, 3, 0, 0], reps: 5, percent: [75, 75, 0, 0])),
                     MainSpec(.bench, sets: [1, 1, 1, 2], reps: [3, 3, 3, 5], percent: [90, 92, 95, 60],
                              backoff: BackoffSpec(sets: [3, 3, 0, 0], reps: 5, percent: [75, 75, 0, 0]))],
                .e: [MainSpec(.front, sets: [4, 4, 2, 4], reps: 5, percent: [70, 72, 75, 45]),
                     MainSpec(.press, sets: [4, 4, 2, 4], reps: 6, percent: [68, 70, 72, 45])]
            ])
    ]

    public static let templates: [SessionTemplate] = [
        SessionTemplate(
            letter: .a, name: "Heavy", tagline: "The big two, moved well.", duration: "~85 min",
            meta: "Rest 3 min on the main lifts · 90 s on the rest · aim RPE 8",
            placement: "Hard session. Put a rest day or an easy one either side of it.",
            accessories: [
                Accessory(name: "Barbell row", setsByBlock: [4, 4, 4], repText: "5", pattern: .hpull,
                          cue: "Torso at 45°, pull to the navel, control the way down. No heaving.",
                          substitution: "Chest-supported row"),
                Accessory(name: "Weighted chin-ups", setsByBlock: [3, 4, 3], repText: "5", pattern: .vpull,
                          cue: "Dumbbell between the feet, or a dip belt. If the fifth rep grinds, drop weight and keep the reps clean.",
                          substitution: "Chin-ups, 3 × max"),
                Accessory(name: "Suitcase carry", setsByBlock: [3, 3, 3], repText: "40 m / side", pattern: .carry,
                          cue: "One heavy dumbbell, ribs down, stay square. 40 m, or four lengths of 10 m, or 45 s — the load matters, the route does not. This is your trunk work.",
                          substitution: "Any single heavy implement, same distance or time")
            ]),
        SessionTemplate(
            letter: .b, name: "Short & fast", tagline: "Forty-five minutes. Nothing to failure.", duration: "~45 min",
            meta: "Rest 90 s throughout · aim RPE 6 · leave feeling fresh",
            placement: "The light one, and the only session conditioning attaches to. Use it between two hard sessions, or on a day you nearly skipped. Short on time: front squats and press only, then leave.",
            accessories: [
                Accessory(name: "Barbell jump squat", setsByBlock: [4, 4, 3], repText: "3", pattern: nil,
                          cue: "Bar on the back, 20–30 kg on it, no more. Every rep leaves the floor and you reset between reps — this is not a set of squats. A throw is built early in the force curve, and heavy bar work alone does not train that end of it.",
                          substitution: "Bodyweight countermovement jumps, same sets and reps"),
                Accessory(name: "Romanian deadlift", setsByBlock: [3, 3, 3], repText: "8", pattern: .hinge,
                          cue: "Light. Bar on the legs, hamstrings do the work, back stays out of it.",
                          substitution: "Single-leg RDL, 8 / side"),
                Accessory(name: "Towel pull-ups", setsByBlock: [3, 3, 3], repText: "max", pattern: .vpull,
                          cue: "One towel over the bar, an end in each hand. The set ends when the hands open, not when the back does — that is the point of it. It trains grip endurance. It does not train grip fighting, and nothing in a gym does.",
                          substitution: "Two towels, one per hand, or a single-towel hang for the same total time"),
                Accessory(name: "Neck harness extension", setsByBlock: [3, 3, 3], repText: "12", pattern: nil,
                          cue: "Harness on, plate hanging, slow through the range — extension, then flexion the same way. Loaded neck work is insurance for being thrown again, not a performance lift, and the injury evidence is thinner than the strength evidence.",
                          substitution: "Palm flat against the head — front, back, each side, 30 s each. Push, hold, nothing moves.")
            ]),
        SessionTemplate(
            letter: .c, name: "Pull volume", tagline: "Deadlift day, and everything that helps it.", duration: "~70 min",
            meta: "Rest 2–3 min after deadlifts · 90 s on the rest · aim RPE 8",
            placement: "Hard session. Never the day before D — the lower back needs the gap.",
            accessories: [
                Accessory(name: "Incline bench", setsByBlock: [2, 2, 2], repText: "8", pattern: .press,
                          cue: "Bench at 30°. Touch high, full lockout, no bounce. Two sets, not four — pressing was the largest pattern in the week and it is the least judo-relevant one.",
                          substitution: "Dumbbell incline press, or close-grip flat bench if nothing tilts"),
                Accessory(name: "Pull-ups", setsByBlock: [4, 4, 4], repText: "6–8", pattern: .vpull,
                          cue: "Overhand, shoulder width. All four sets at 8 → add weight next time.",
                          substitution: "Lat pulldown, 4 × 10"),
                Accessory(name: "Bulgarian split squat", setsByBlock: [3, 3, 3], repText: "10 / leg", pattern: .squat,
                          cue: "Rear foot on a bench, front shin near vertical, dumbbells at the sides. One leg at a time finds the weak side a barbell squat hides.",
                          substitution: "Walking lunge, 3 × 20 steps"),
                Accessory(name: "Farmer carry", setsByBlock: [3, 4, 3], repText: "40 m", pattern: .carry,
                          cue: "Heaviest you can hold without the grip failing early. Tall, no shrug. 40 m, or four lengths of 10 m, or 45 s.",
                          substitution: "Dumbbell carry, same distance or time")
            ]),
        SessionTemplate(
            letter: .d, name: "Heavy II", tagline: "Fewer sets. More weight. Short and mean.", duration: "~65 min",
            meta: "Rest 3–4 min on the main lifts · 2 min on the rest · aim RPE 8–9",
            placement: "The heaviest session of the week. Give it a clear day before it.",
            accessories: [
                Accessory(name: "Pendlay row", setsByBlock: [4, 4, 4], repText: "5", pattern: .hpull,
                          cue: "Bar dead on the floor between reps. Explode up, strict torso.",
                          substitution: "Barbell row from the hang"),
                Accessory(name: "Dips", setsByBlock: [3, 3, 3], repText: "8–12", pattern: .press,
                          cue: "Slight forward lean, elbows tucked. Add weight once 12 is easy across all three sets.",
                          substitution: "Close-grip bench, 3 × 10")
            ]),
        SessionTemplate(
            letter: .e, name: "Volume & chassis", tagline: "Long, steady, unglamorous. Where the base is built.", duration: "~65 min",
            meta: "Rest 2 min on the main lifts · 60–90 s on the rest · aim RPE 7–8",
            placement: "Moderate. Fine the day after anything, including D.",
            accessories: [
                Accessory(name: "Romanian deadlift", setsByBlock: [4, 4, 3], repText: "8", pattern: .hinge,
                          cue: "Heavier than session B, still controlled. The stretch under the hamstrings is the whole point.",
                          substitution: "Dumbbell RDL"),
                Accessory(name: "Chest-supported row", setsByBlock: [4, 4, 4], repText: "10", pattern: .hpull,
                          cue: "Chest stays on the pad. Pull with the elbows, pause a beat at the top.",
                          substitution: "Seated cable row"),
                Accessory(name: "Dumbbell swing", setsByBlock: [5, 5, 4], repText: "20", pattern: .hinge,
                          cue: "One dumbbell on end, hip snap, not a squat. 30 s work, 30 s rest, straight through. This is the week's third piece of energy-system work — it is why nothing else gets bolted onto session E.",
                          substitution: "Kettlebell if the gym has one, same timing")
            ])
    ]

    public static func template(for letter: SessionLetter) -> SessionTemplate {
        // allCases order matches the template array; the force-free lookup keeps it honest.
        templates.first { $0.letter == letter } ?? templates[0]
    }

    // MARK: Session generation — the port of items()

    /// Everything prescribed for one session, main lifts first, resolved for this week.
    public static func exercises(forSession index: Int) -> [Exercise] {
        let m = SessionMeta(index: index)
        var out: [Exercise] = []

        for (xi, spec) in (m.block.main[m.letter] ?? []).enumerated() {
            if m.isTest && spec.isTestLift {
                out.append(Exercise(id: "m\(xi)", kind: .main, lift: spec.lift, name: spec.lift.label,
                                    setCount: 1, repTarget: 3, repText: "3", percentOfTM: nil,
                                    pattern: spec.lift.pattern, tag: nil, isBackoff: false,
                                    isTestTop: true, cue: nil, substitution: nil))
                continue
            }
            let sets = spec.sets[m.weekInBlock]
            let reps = spec.reps[m.weekInBlock]
            let pct  = spec.percent[m.weekInBlock]
            guard sets > 0, pct > 0 else { continue }
            out.append(Exercise(id: "m\(xi)", kind: .main, lift: spec.lift, name: spec.lift.label,
                                setCount: sets, repTarget: reps, repText: "\(reps)", percentOfTM: pct,
                                pattern: spec.lift.pattern, tag: spec.tag, isBackoff: false,
                                isTestTop: false, cue: nil, substitution: nil))
            if let b = spec.backoff {
                let bs = b.sets[m.weekInBlock], br = b.reps[m.weekInBlock], bp = b.percent[m.weekInBlock]
                if bs > 0, bp > 0 {
                    out.append(Exercise(id: "x\(xi)", kind: .main, lift: spec.lift, name: spec.lift.label,
                                        setCount: bs, repTarget: br, repText: "\(br)", percentOfTM: bp,
                                        pattern: spec.lift.pattern, tag: nil, isBackoff: true,
                                        isTestTop: false, cue: nil, substitution: nil))
                }
            }
        }

        for (ai, acc) in m.template.accessories.enumerated() {
            var sets = acc.setsByBlock[m.blockIndex]
            let isTaper = (m.block.taperWeekInBlock == m.weekInBlock) && !m.isTest && !m.isEasy
            if m.isTest                 { sets = max(1, sets - 2) }
            else if m.isEasy || isTaper { sets = max(1, sets - 1) }
            out.append(Exercise(id: "a\(ai)", kind: .accessory, lift: nil, name: acc.name,
                                setCount: sets, repTarget: Int(acc.repText), repText: acc.repText,
                                percentOfTM: nil, pattern: acc.pattern, tag: nil, isBackoff: false,
                                isTestTop: false, cue: acc.cue, substitution: acc.substitution))
        }
        return out
    }

    // MARK: Conditioning

    /// Zone-2 minutes per week, weeks 1–12. Base first, then hold through the heaviest
    /// lifting block, then the two-week wind-down into the test.
    private static let engineMinutesByWeek: [Double] =
        [30, 35, 40, 30, 40, 45, 45, 30, 45, 45, 40, 25]

    /// 4-minute interval blocks per week. Weeks 1–2 build a base before anything hard lands
    /// on it; deload weeks and the test week carry none.
    private static let intervalBlocksByWeek: [Int] =
        [0, 0, 2, 0, 3, 3, 3, 0, 4, 4, 4, 0]

    /// Energy-system work attached to one session. Never part of `exercises(forSession:)`.
    ///
    /// Judo is a chain of short maximal efforts whose recovery is paid for aerobically —
    /// oxidative ≈ 68 %, ATP-PCr ≈ 28 %, glycolytic ≈ 4 % across a whole bout (Julio et al.
    /// 2017, IJSPP 12:676–683). So the base is built first and the intervals are copied from
    /// the contest, not from a fashion: 20 s on, 10 s off, eight times, which is one match
    /// (Franchini et al. 2011, Sports Med 41:147–166; Tabata et al. 1996, MSSE 28:1327–1330).
    ///
    /// Placement follows the interference evidence: never inside 24 h before A, C or D, the
    /// hard work always attached to B and always after the bar (Robineau et al. 2016, JSCR
    /// 30:672–683), and the bike ahead of the treadmill for anything above easy (Wilson et al.
    /// 2012, JSCR 26:2293–2307).
    public static func conditioning(forSession index: Int) -> [ConditioningItem] {
        let m = SessionMeta(index: index)
        let minutes = engineMinutesByWeek[m.week - 1]
        let blocks  = intervalBlocksByWeek[m.week - 1]
        let easy    = m.isEasy || m.isTest

        func engine() -> ConditioningItem {
            ConditioningItem(
                id: "c0", name: "Engine", when: .restDay,
                detail: "\(Int(minutes)) min continuous on the bike, or the treadmill at 6 % or more and walking."
                    + (easy ? " Easy week — one of these, and nothing else." : ""),
                anchor: "60–70 % of max heart rate. You can hold a sentence. If you cannot, the resistance is wrong, not you.",
                targetMinutes: minutes)
        }

        switch m.letter {
        case .a:
            return [engine()]
        case .c:
            // A deload week keeps one easy piece and nothing else. The test week keeps both,
            // at 25 min: aerobic fitness does not decay in seven days (Mujika & Padilla 2000,
            // Sports Med 30:79–87), and what a taper removes is intensity, not frequency.
            return m.isEasy ? [] : [engine()]
        case .b:
            guard blocks > 0 else { return [] }
            let rest = m.week >= 10 ? 2 : 3
            let total = Double(blocks) * 4 + Double(blocks - 1) * Double(rest)
            return [ConditioningItem(
                id: "c1", name: "Randori intervals", when: .afterSession,
                detail: "Bike or rower, not the treadmill. 8 × (20 s hard : 10 s easy) is one 4 min block — that is one contest. \(blocks) blocks, \(rest) min easy spinning between them.",
                anchor: "The eighth interval matches the first within 10 %. If it collapses, the resistance was too high. Log the machine's number for block one — same machine every time, and it becomes the only fitness test you can run without a partner.",
                targetMinutes: total)]
        default:
            return []
        }
    }
}
