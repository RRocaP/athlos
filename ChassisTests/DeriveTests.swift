//  DeriveTests.swift — Chassis
//
//  The one-pass derive, the clock-dependent read, and the armour evaluator.
//  The anchor case is the smoke run in architecture.md §2:
//      5 × 100 × 5 sealed → tonnage 2500, mainSets 5, xp 90, men rank 1, set rarity none.

import XCTest
@testable import Chassis

final class DeriveTests: XCTestCase {

    // MARK: - Helpers

    /// A log with a squat max and `count` working sets logged into session 0's first main lift.
    private func log(sets count: Int, kg: Double, reps: Int, feel: Feel,
                     sealedOn date: Date? = nil) throws -> TrainingLog {
        var log = TrainingLog()
        log.maxes[.squat] = TrainingMax(weightKg: 120, reps: 5)
        let main = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .main })
        for i in 0..<count {
            log[SetKey(session: 0, exerciseID: main.id, setIndex: i)] =
                .worked(kg: kg, reps: reps, feel: feel, at: date)
        }
        if let date { log.sealed[0] = date }
        return log
    }

    // MARK: - The anchor

    func testTheSmokeRun() throws {
        let when = Date(timeIntervalSince1970: 1_771_354_800)
        let d = DerivedMetrics.compute(from: try log(sets: 5, kg: 100, reps: 5, feel: .smooth,
                                                     sealedOn: when))

        XCTAssertEqual(d.stats.tonnage, 2500, "5 × 100 × 5 → 2500 kg")
        XCTAssertEqual(d.stats.mainSets, 5)
        XCTAssertEqual(d.stats.accessorySets, 0)
        XCTAssertEqual(d.stats.sealed, 1)
        XCTAssertEqual(d.xp, 90, "8×5 mainSets + 2×5 smooth + 40×1 sealed = 90")

        let metrics = d.armourMetrics(longestWeekStreak: 0)
        let evaluated = ArmourEvaluator.evaluate(metrics: metrics, highWater: [:])
        XCTAssertEqual(evaluated.ranks[.men], .common, "One sealed session forges the helm.")
        XCTAssertEqual(ArmourEvaluator.setRarity(evaluated.ranks), .none,
                       "The set stands at its weakest piece, and five slots are unforged.")
    }

    // MARK: - What counts, and what does not

    /// A set with a zero weight is logged but is fed to no number. It is a void set.
    func testZeroWeightSetsAreExcludedFromEveryNumber() throws {
        var l = try log(sets: 3, kg: 100, reps: 5, feel: .solid)
        let main = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .main })
        l[SetKey(session: 0, exerciseID: main.id, setIndex: 3)] =
            .worked(kg: 0, reps: 5, feel: .solid, at: nil)
        l[SetKey(session: 0, exerciseID: main.id, setIndex: 4)] =
            .worked(kg: 100, reps: 0, feel: .solid, at: nil)

        let d = DerivedMetrics.compute(from: l)
        XCTAssertEqual(d.stats.tonnage, 1500, "Only the three real sets carry tonnage.")
        XCTAssertEqual(d.stats.mainSets, 5, "They were still logged — they just carry no maths.")
        XCTAssertEqual(d.stats.voidSets, 2)
        XCTAssertEqual(d.feelSequence.count, 3, "A void set has no feel worth counting.")
    }

    /// An accessory is a tick. It can never pretend to have carried a weight.
    func testAccessoryTicksCarryNoTonnage() throws {
        var l = TrainingLog()
        let accessory = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .accessory })
        for i in 0..<accessory.setCount {
            l[SetKey(session: 0, exerciseID: accessory.id, setIndex: i)] = .ticked(at: nil)
        }
        let d = DerivedMetrics.compute(from: l)
        XCTAssertEqual(d.stats.tonnage, 0)
        XCTAssertEqual(d.stats.mainSets, 0)
        XCTAssertEqual(d.stats.accessorySets, accessory.setCount)
    }

    /// Pattern coverage is counted only inside sessions the athlete actually sealed.
    func testPatternCoverageOnlyCountsSealedSessions() throws {
        let unsealed = DerivedMetrics.compute(from: try log(sets: 5, kg: 100, reps: 5, feel: .solid))
        XCTAssertEqual(unsealed.patterns[.squat]?.done ?? 0, 0)
        XCTAssertEqual(unsealed.patterns[.squat]?.prescribed ?? 0, 0)

        let sealed = DerivedMetrics.compute(from: try log(sets: 5, kg: 100, reps: 5, feel: .solid,
                                                          sealedOn: Date()))
        XCTAssertEqual(sealed.patterns[.squat]?.done, 5)
        XCTAssertGreaterThan(sealed.patterns[.squat]?.prescribed ?? 0, 0)
    }

    // MARK: - Personal records

    /// The first entry for a lift sets the bar; it is not itself a record. Beating it is.
    func testFirstSetIsNotAPersonalRecordButBeatingItIs() throws {
        var l = TrainingLog()
        let s0 = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.lift == .squat && !$0.isBackoff })
        l[SetKey(session: 0, exerciseID: s0.id, setIndex: 0)] =
            .worked(kg: 100, reps: 5, feel: .solid, at: nil)

        XCTAssertEqual(DerivedMetrics.compute(from: l).stats.personalRecords, 0,
                       "There was no previous best to beat.")

        l[SetKey(session: 0, exerciseID: s0.id, setIndex: 1)] =
            .worked(kg: 110, reps: 5, feel: .solid, at: nil)
        let d = DerivedMetrics.compute(from: l)
        XCTAssertEqual(d.stats.personalRecords, 1)
        XCTAssertEqual(d.bestEstimated1RM[.squat] ?? 0,
                       (LoadMath.epley1RM(kg: 110, reps: 5) * 10).rounded() / 10, accuracy: 0.05)
    }

    /// A back-off set is real work but it is not a record attempt.
    /// Session 43 is Sharpen D on a working week — the only shape that prescribes back-offs.
    func testBackoffSetsNeverSetRecords() throws {
        let session = 43
        let items = Programme.exercises(forSession: session)
        let backoff = try XCTUnwrap(items.first(where: \.isBackoff))
        var l = TrainingLog()
        for i in 0..<backoff.setCount {
            l[SetKey(session: session, exerciseID: backoff.id, setIndex: i)] =
                .worked(kg: 200, reps: 5, feel: .solid, at: nil)
        }
        let d = DerivedMetrics.compute(from: l)
        XCTAssertGreaterThan(d.stats.tonnage, 0, "It still counts as work.")
        XCTAssertEqual(d.stats.personalRecords, 0)
        XCTAssertNil(d.trend[backoff.lift ?? .squat], "A back-off set is not a point on the trend.")
    }

    // MARK: - The clock-dependent read

    /// Week streaks are counted on local-Monday week keys and must survive a DST boundary.
    /// Europe/Madrid changed clocks on 29 March 2026; these four weeks straddle it.
    func testWeekStreakAcrossADaylightSavingBoundary() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Madrid"))

        var l = TrainingLog()
        l.maxes[.squat] = TrainingMax(weightKg: 120, reps: 5)
        // One sealed session in each of four consecutive weeks, spanning the clock change.
        let days = [
            DateComponents(year: 2026, month: 3, day: 17, hour: 19),
            DateComponents(year: 2026, month: 3, day: 24, hour: 19),
            DateComponents(year: 2026, month: 3, day: 31, hour: 19),   // after the change
            DateComponents(year: 2026, month: 4, day: 7,  hour: 19)
        ]
        for (i, comps) in days.enumerated() {
            let date = try XCTUnwrap(calendar.date(from: comps))
            let main = try XCTUnwrap(Programme.exercises(forSession: i).first { $0.kind == .main })
            l[SetKey(session: i, exerciseID: main.id, setIndex: 0)] =
                .worked(kg: 100, reps: 5, feel: .solid, at: date)
            l.sealed[i] = date
        }

        let d = DerivedMetrics.compute(from: l)
        let now = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 4, day: 8, hour: 12)))
        let read = LoadRead.compute(d, now: now, calendar: calendar)

        XCTAssertEqual(read.longestWeekStreak, 4,
                       "Four consecutive weeks, and the DST change is not a gap.")
        XCTAssertEqual(read.datedSessions, 4)
        XCTAssertEqual(read.daysSinceLast, 0, "17 hours ago is still today.")
    }

    /// With nothing dated, every clock-dependent reading stays empty rather than confident.
    func testLoadReadSaysNothingWithoutHistory() {
        let read = LoadRead.compute(DerivedMetrics.compute(from: TrainingLog()), now: Date())
        XCTAssertEqual(read.datedSessions, 0)
        XCTAssertNil(read.ratio, "An acute:chronic ratio on no data is a fabrication.")
        XCTAssertNil(read.band)
        XCTAssertNil(read.daysSinceLast)
        XCTAssertNil(read.projectedFinish)
        XCTAssertEqual(read.weekStreak, 0)
    }

    // MARK: - Armour

    /// A metric that can fall must never take a piece back.
    func testHighWaterNeverGivesAPieceBack() {
        let forged = ArmourEvaluator.evaluate(metrics: [.men: 20], highWater: [:])
        XCTAssertEqual(forged.ranks[.men], .rare, "20 sealed clears the Magic threshold (15).")

        let fallen = ArmourEvaluator.evaluate(metrics: [.men: 1], highWater: forged.highWater)
        XCTAssertEqual(fallen.ranks[.men], .rare, "The quantity fell; the rank does not.")
        XCTAssertEqual(fallen.highWater[.men], .rare)
    }

    /// The set tier is literally the floor of the six slots.
    func testSetRarityIsTheFloorOfTheSix() {
        var ranks: [ArmourSlot: Rarity] = [:]
        for slot in ArmourSlot.allCases { ranks[slot] = .mythic }
        XCTAssertEqual(ArmourEvaluator.setRarity(ranks), .mythic)

        ranks[.men] = .legendary
        XCTAssertEqual(ArmourEvaluator.setRarity(ranks), .legendary,
                       "One piece short of Mythic and the set is not Mythic.")

        ranks[.sune] = .common
        XCTAssertEqual(ArmourEvaluator.setRarity(ranks), .common)

        ranks[.sune] = Rarity.none
        XCTAssertEqual(ArmourEvaluator.setRarity(ranks), Rarity.none)
    }

    /// Every threshold table is ascending and has one entry per rank, so `rawRarity` is monotone.
    /// A piece's own table stops at its Mythic ceiling; the arc is the evaluator's, not the piece's.
    func testThresholdsAreWellFormedAndMonotone() {
        for piece in ArmourCatalogue.pieces {
            XCTAssertEqual(piece.thresholds.count, 5, "\(piece.name) needs five thresholds")
            XCTAssertEqual(piece.flavourByRank.count, 5, "\(piece.name) needs five flavours")
            XCTAssertEqual(piece.thresholds, piece.thresholds.sorted(),
                           "\(piece.name) thresholds are not ascending")
            XCTAssertEqual(Set(piece.thresholds).count, 5, "\(piece.name) repeats a threshold")

            XCTAssertEqual(piece.rawRarity(for: 0), Rarity.none)
            XCTAssertEqual(piece.rawRarity(for: piece.thresholds[0]), .common)
            XCTAssertEqual(piece.rawRarity(for: piece.thresholds[3]), .legendary)
            XCTAssertEqual(piece.rawRarity(for: piece.thresholds[4]), .mythic)
            XCTAssertEqual(piece.rawRarity(for: piece.thresholds[4] * 10), .mythic,
                           "There is nothing above Mythic.")
            XCTAssertEqual(piece.rawRarity(for: piece.thresholds[1] - 0.001), .common)
            XCTAssertEqual(piece.threshold(for: .mythic), piece.thresholds[4])
        }
    }

    /// Every rank a piece can hold has copy behind it. No rank shows an empty string.
    func testEveryRankHasFlavour() {
        for piece in ArmourCatalogue.pieces {
            for rarity in Rarity.allCases {
                XCTAssertFalse(piece.flavour(for: rarity).isEmpty,
                               "\(piece.name) at \(rarity) has no flavour text")
            }
            XCTAssertNil(piece.threshold(for: Rarity.none))
        }
    }
}
