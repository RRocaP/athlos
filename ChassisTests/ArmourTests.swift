//  ArmourTests.swift — Chassis
//
//  The five-tier ladder (Normal · Magic · Rare · Legendary · Mythic) and its two promises:
//  a rank is earned by turning up over the whole arc, and nothing already earned is ever
//  taken back — not by a missed week, not by an app update.

import XCTest
@testable import Chassis

final class ArmourTests: XCTestCase {

    // MARK: - Helpers

    /// A fixed calendar so a week boundary cannot move under the test.
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Madrid")!
        c.firstWeekday = 2
        return c
    }()

    /// Monday, 2 March 2026, 18:00 Madrid.
    private var monday: Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 18))!
    }

    /// Every one of the sixty sessions done exactly as written — every main set at the
    /// prescribed weight and reps (the week-12 top triple at the training max), every
    /// accessory ticked, every session sealed — dated `dayOffsets[i]` days after `monday`.
    /// The dates are the only thing a caller varies, so two logs built here move the same
    /// kilos through the same sets and differ only in *when*.
    private func programmeDoneAsWritten(dayOffsets: [Int]) -> TrainingLog {
        var log = TrainingLog()
        log.maxes[.squat] = TrainingMax(weightKg: 142.5, reps: 3)
        log.maxes[.dead]  = TrainingMax(weightKg: 180, reps: 2)
        log.maxes[.bench] = TrainingMax(weightKg: 97.5, reps: 5)
        log.maxes[.press] = TrainingMax(weightKg: 62.5, reps: 6)
        log.maxes[.front] = TrainingMax(weightKg: 100, reps: 4)
        for i in 0..<totalSessions {
            let date = calendar.date(byAdding: .day, value: dayOffsets[i], to: monday)!
            for ex in Programme.exercises(forSession: i) {
                for k in 0..<ex.setCount {
                    let key = SetKey(session: i, exerciseID: ex.id, setIndex: k)
                    if ex.kind == .accessory { log[key] = .ticked(at: date); continue }
                    let kg: Double
                    if ex.isTestTop, let lift = ex.lift, let tm = log.trainingMax(lift) { kg = tm }
                    else { kg = log.targetKg(session: i, exercise: ex) ?? 60 }
                    log[key] = .worked(kg: kg, reps: ex.repTarget ?? 3, feel: .solid, at: date)
                }
            }
            log.sealed[i] = date
        }
        log.cursor = totalSessions - 1
        return log
    }

    /// Five a week — Mon, Tue, Thu, Fri, Sat — for twelve unbroken weeks.
    private var steadyOffsets: [Int] {
        (0..<12).flatMap { w in [0, 1, 3, 4, 5].map { w * 7 + $0 } }
    }

    /// The same sixty sessions in bursts: three weeks on, one week off, four times over.
    /// The longest run is three weeks.
    private var burstOffsets: [Int] {
        (0..<12).flatMap { w in [0, 1, 3, 4, 5].map { (w + w / 3) * 7 + $0 } }
    }

    private func armour(_ log: TrainingLog) -> (metrics: [ArmourSlot: Double], ranks: [ArmourSlot: Rarity]) {
        let d = DerivedMetrics.compute(from: log)
        let last = log.sealed.values.max() ?? monday
        let read = LoadRead.compute(d, now: last.addingTimeInterval(86_400), calendar: calendar)
        let metrics = d.armourMetrics(longestWeekStreak: read.longestWeekStreak)
        return (metrics, ArmourEvaluator.evaluate(metrics: metrics, highWater: [:]).ranks)
    }

    // MARK: - The words

    /// Raw values are persisted and frozen; the tier words are what the athlete reads.
    func testTheLadderIsFiveTiersAboveUnforged() {
        XCTAssertEqual(Rarity.allCases.map(\.rawValue), [0, 1, 2, 3, 4, 5])
        XCTAssertEqual(Rarity.allCases.compactMap(\.lootLabel),
                       ["Normal", "Magic", "Rare", "Legendary", "Mythic"])
        XCTAssertEqual(Rarity.legendary.next, .mythic)
        XCTAssertNil(Rarity.mythic.next, "There is nothing above Mythic.")
        XCTAssertNil(Rarity.none.lootLabel)
        for r in Rarity.allCases where r != .none {
            XCTAssertNotNil(r.tierName, "\(r) has no material")
            XCTAssertNotNil(r.shortName, "\(r) has no short material")
            XCTAssertNotNil(r.materialNote, "\(r) has no material note")
        }
    }

    // MARK: - An existing log

    /// A log written by the four-tier app — real file, real `armourHighWater` and `revealed`
    /// maps in it — loads with every rank exactly where it was and announces nothing.
    @MainActor
    func testAFourTierSavedLogLoadsWithIdenticalRanksAndFiresNoReveal() throws {
        let fixture = try XCTUnwrap(
            Bundle(for: ArmourTests.self).url(forResource: "legacy-four-tier-log", withExtension: "json"),
            "the legacy fixture is missing from the test bundle")
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("ChassisArmourTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = FileTrainingLogStore(directory: directory)
        try FileManager.default.copyItem(at: fixture, to: persistence.fileURL)

        let saved = try persistence.load()
        XCTAssertEqual(saved.armourHighWater.values.max(), .rare, "The fixture predates Mythic.")
        XCTAssertFalse(saved.armourHighWater.isEmpty)
        XCTAssertEqual(saved.armourHighWater, saved.revealed, "Everything it earned, it was shown.")

        let store = AppStore(persistence: persistence)
        for slot in ArmourSlot.allCases {
            XCTAssertEqual(store.ranks[slot], saved.armourHighWater[slot] ?? Rarity.none,
                           "\(slot) changed rank on upgrade")
        }
        XCTAssertEqual(store.log.armourHighWater, saved.armourHighWater)
        XCTAssertEqual(store.setRarity, saved.seenSetRarity)
        XCTAssertTrue(store.pendingReveals.isEmpty, "Upgrade fired \(store.pendingReveals)")
    }

    // MARK: - Consistency

    /// Sixty sessions, five a week, twelve unbroken weeks, everything as written: every slot
    /// stands Mythic and so does the set. The full Mythic set *is* the programme completed.
    func testTheProgrammeDoneAsWrittenReachesMythicOnEverySlot() {
        let log = programmeDoneAsWritten(dayOffsets: steadyOffsets)
        let (metrics, ranks) = armour(log)

        XCTAssertEqual(metrics[.men], 60)
        XCTAssertEqual(metrics[.tare], 12)
        for slot in ArmourSlot.allCases {
            XCTAssertEqual(ranks[slot], .mythic, "\(slot) at \(metrics[slot] ?? 0) is not Mythic")
        }
        XCTAssertEqual(ArmourEvaluator.setRarity(ranks), .mythic)
        for slot in ArmourSlot.allCases {
            let standing = ArmourStanding(slot: slot, rarity: .mythic, metrics: metrics)
            XCTAssertNil(standing.goal, "\(slot) at Mythic still owes something")
            XCTAssertNil(standing.nextLine)
        }
    }

    /// The same sixty sessions — same kilos, same sets, same records — in three-week bursts
    /// with a week off between them. Nothing reaches Mythic: the arc was never held.
    func testTheSameTonnageWithABrokenStreakIsNotMythic() {
        let steady = armour(programmeDoneAsWritten(dayOffsets: steadyOffsets))
        let bursts = armour(programmeDoneAsWritten(dayOffsets: burstOffsets))

        XCTAssertEqual(bursts.metrics[.dou], steady.metrics[.dou], "Tonnage is identical by construction.")
        XCTAssertEqual(bursts.metrics[.koteL], steady.metrics[.koteL])
        XCTAssertEqual(bursts.metrics[.koteR], steady.metrics[.koteR])
        XCTAssertEqual(bursts.metrics[.sune], steady.metrics[.sune])
        XCTAssertEqual(bursts.metrics[.men], 60, "Every session was still sealed.")
        XCTAssertEqual(bursts.metrics[.tare], 3, "The longest run is three weeks.")

        for slot in ArmourSlot.allCases {
            XCTAssertNotEqual(bursts.ranks[slot], .mythic, "\(slot) reached Mythic without the arc")
        }
        XCTAssertEqual(bursts.ranks[.dou], .legendary, "The tonnage ceiling alone buys Legendary, not Mythic.")
        XCTAssertEqual(bursts.ranks[.men], .legendary, "Sixty seals without the run stop at Legendary.")
        XCTAssertEqual(bursts.ranks[.tare], .common)
        XCTAssertEqual(ArmourEvaluator.setRarity(bursts.ranks), .common)
    }

    /// One unsealed session is one short of the programme, and the helm — and so the set —
    /// stays Legendary.
    func testTheMythicSetMeansEverySessionWasSealed() {
        var log = programmeDoneAsWritten(dayOffsets: steadyOffsets)
        log.sealed[30] = nil
        let (metrics, ranks) = armour(log)
        XCTAssertEqual(metrics[.men], 59)
        XCTAssertEqual(ranks[.men], .legendary)
        XCTAssertEqual(ArmourEvaluator.setRarity(ranks), .legendary)
    }

    /// A broken run does not take a rank back, and the second run can still reach the arc.
    func testAMissedWeekTakesNothingBack() {
        var metrics: [ArmourSlot: Double] = [.men: 45, .dou: 100_000, .tare: 10,
                                             .koteL: 330, .koteR: 20, .sune: 250]
        let earned = ArmourEvaluator.evaluate(metrics: metrics, highWater: [:])
        XCTAssertEqual(earned.ranks[.tare], .legendary)

        // The athlete goes quiet: the quantities that can fall, fall; the streak is a *longest*
        // and cannot. The high-water mark carries every rank across.
        metrics[.men] = 44
        metrics[.koteR] = 19
        let after = ArmourEvaluator.evaluate(metrics: metrics, highWater: earned.highWater)
        XCTAssertEqual(after.ranks, earned.ranks)
    }

    // MARK: - What is owed

    /// At Legendary with the piece's own ceiling already cleared, the "next" line names the
    /// arc — never "0 more tonnage".
    func testTheNextLineNamesTheArcOnceThePieceOwnCeilingIsMet() throws {
        var metrics: [ArmourSlot: Double] = [.men: 50, .dou: 125_000, .tare: 8,
                                             .koteL: 100, .koteR: 3, .sune: 50]
        var ranks = ArmourEvaluator.evaluate(metrics: metrics, highWater: [:]).ranks
        XCTAssertEqual(ranks[.dou], .legendary, "125 t clears the Mythic ceiling but the arc is short.")

        var standing = ArmourStanding(slot: .dou, rarity: .legendary, metrics: metrics)
        var goal = try XCTUnwrap(standing.goal)
        XCTAssertTrue(goal.isArc)
        XCTAssertEqual(goal.measured, .men)
        XCTAssertEqual(goal.remaining, 4)
        XCTAssertEqual(standing.nextLine, "4 more sealed → Mythic")
        XCTAssertEqual(standing.affixes.last, .init("54", "sealed to mythic"))

        metrics[.men] = 54
        standing = ArmourStanding(slot: .dou, rarity: .legendary, metrics: metrics)
        goal = try XCTUnwrap(standing.goal)
        XCTAssertEqual(goal.measured, .tare)
        XCTAssertEqual(standing.nextLine, "10 weeks in a row → Mythic")

        metrics[.tare] = 10
        ranks = ArmourEvaluator.evaluate(metrics: metrics, highWater: [:]).ranks
        XCTAssertEqual(ranks[.dou], .mythic)
        standing = ArmourStanding(slot: .dou, rarity: .mythic, metrics: metrics)
        XCTAssertNil(standing.goal)
        XCTAssertEqual(standing.affixes.last, .init("—", "at peak"))

        // Below the ceiling the piece's own quantity is what is owed, arc or no arc.
        let sleeve = ArmourStanding(slot: .koteR, rarity: .common, metrics: metrics)
        XCTAssertEqual(sleeve.goal?.isArc, false)
        XCTAssertEqual(sleeve.nextLine, "3 more records → Magic")
        XCTAssertEqual(sleeve.goal?.fraction ?? -1, (3.0 - 1) / (6 - 1), accuracy: 0.0001)

        // A streak is stated as its target: the run that counts may not be the current one.
        let tassets = ArmourStanding(slot: .tare, rarity: .none, metrics: [:])
        XCTAssertEqual(tassets.nextLine, "2 weeks in a row → Normal")
    }

    /// The published rule and the evaluator can never disagree about the numbers.
    func testTheArcCopyCarriesTheEvaluatorNumbers() {
        XCTAssertTrue(Copy.Armour.arc.contains("\(Int(ArmourEvaluator.arcSealed)) sessions sealed"))
        XCTAssertTrue(Copy.Armour.arc.contains("\(Int(ArmourEvaluator.arcStreak)) weeks in a row"))
    }
}
