//  ProgrammeTests.swift — Chassis
//
//  The programme and the load maths, gated against the numbers in architecture.md §2, which
//  were themselves produced by running the original JavaScript under node. Nothing in this
//  file was eyeballed: every expectation is either a smoke value from that run or a property
//  the spec states in prose ("deltas always on the 2.5 grid", "1 rep passes through").

import XCTest
@testable import Chassis

final class ProgrammeTests: XCTestCase {

    // MARK: - meta(): position is derived from the index alone

    func testMetaAcrossTheCycle() {
        let first = SessionMeta(index: 0)
        XCTAssertEqual(first.week, 1)
        XCTAssertEqual(first.blockIndex, 0)
        XCTAssertEqual(first.weekInBlock, 0)
        XCTAssertEqual(first.letter, .a)
        XCTAssertFalse(first.isEasy)
        XCTAssertFalse(first.isTest)

        let light = SessionMeta(index: 15)          // week 4 — the deload of block 1
        XCTAssertEqual(light.week, 4)
        XCTAssertEqual(light.blockIndex, 0)
        XCTAssertTrue(light.isEasy)
        XCTAssertFalse(light.isTest)

        let test = SessionMeta(index: 55)           // week 12 — the test week
        XCTAssertEqual(test.week, 12)
        XCTAssertEqual(test.blockIndex, 2)
        XCTAssertEqual(test.letter, .a)
        XCTAssertTrue(test.isTest)
        XCTAssertFalse(test.isEasy, "Test week is never also a deload week.")

        XCTAssertEqual(SessionMeta(index: 58).letter, .d)
        XCTAssertEqual(SessionMeta(index: 59).week, 12)
    }

    /// A hand-edited file must not be able to point the cursor off the programme.
    func testMetaClampsOutOfRangeIndices() {
        XCTAssertEqual(SessionMeta(index: -7).index, 0)
        XCTAssertEqual(SessionMeta(index: 999).index, totalSessions - 1)
    }

    // MARK: - items(): session shapes

    func testSessionShapes() {
        // architecture.md §2 smoke run.
        let s0 = Programme.exercises(forSession: 0)
        XCTAssertEqual(s0.count, 5, "session 0 wk1 Build A → 5 items")
        // Was 21. The barbell row went 5 → 4 sets in every block: session A's pressing and
        // rowing volume was above the band any meta-analysis shows a strength return for
        // (Ralston et al. 2017, Sports Med 47:2585–2601), and 24 sets never fitted the clock.
        XCTAssertEqual(s0.reduce(0) { $0 + $1.setCount }, 20, "session 0 → 20 sets")

        // Was 14, for the same one-set reason carried through the deload trim.
        XCTAssertEqual(Programme.exercises(forSession: 15).reduce(0) { $0 + $1.setCount }, 13,
                       "session 15 wk4 (light) → 13 sets")
        XCTAssertEqual(Programme.exercises(forSession: 55).reduce(0) { $0 + $1.setCount }, 6,
                       "session 55 wk12 test A → 6 sets")
        XCTAssertEqual(Programme.exercises(forSession: 58).reduce(0) { $0 + $1.setCount }, 7,
                       "session 58 wk12 D → 7 sets")
    }

    /// Week 12 substitutes a single top triple for the prescribed main work, and that set
    /// carries no percentage — there is nothing to compute a target from.
    func testWeekTwelveSubstitutesTheTopTriple() {
        let tops = Programme.exercises(forSession: 55).filter(\.isTestTop)
        XCTAssertFalse(tops.isEmpty, "The test week must prescribe a top triple.")
        for top in tops {
            XCTAssertEqual(top.setCount, 1)
            XCTAssertEqual(top.repTarget, 3)
            XCTAssertNil(top.percentOfTM, "A test top single is never a percentage of the TM.")
            XCTAssertEqual(top.kind, .main)
        }
    }

    /// The accessory trim: -1 set on a light week, -2 on the test week, never below 1.
    /// Both comparisons are made *inside* the same block, because the accessory set count
    /// also varies by block and mixing the two would test nothing.
    func testAccessoryTrims() {
        func accessories(_ i: Int) -> [Exercise] {
            Programme.exercises(forSession: i).filter { $0.kind == .accessory }
        }
        // Block 1: session 0 is week 1 (normal), session 15 is week 4 (light).
        let block1Normal = accessories(0)
        let light = accessories(15)
        XCTAssertEqual(block1Normal.count, light.count)
        for (n, l) in zip(block1Normal, light) {
            XCTAssertEqual(l.setCount, max(1, n.setCount - 1), "\(n.name) on a light week")
        }

        // Block 3: session 40 is week 9 (normal), session 55 is week 12 (the test week).
        let block3Normal = accessories(40)
        let test = accessories(55)
        XCTAssertEqual(block3Normal.count, test.count)
        for (n, t) in zip(block3Normal, test) {
            XCTAssertEqual(t.setCount, max(1, n.setCount - 2), "\(n.name) on the test week")
        }
    }

    /// Sharpen (block 3) session D carries back-off rows behind its main lifts — on its
    /// working weeks. Session 43 is week 9 D; the test week substitutes them away entirely.
    func testSharpenDHasBackoffRows() {
        XCTAssertEqual(SessionMeta(index: 43).letter, .d)
        XCTAssertEqual(SessionMeta(index: 43).blockIndex, 2)

        let backoffs = Programme.exercises(forSession: 43).filter(\.isBackoff)
        XCTAssertEqual(backoffs.count, 2, "Sharpen D backs off behind both main lifts.")
        for row in backoffs {
            XCTAssertEqual(row.kind, .main)
            XCTAssertTrue(row.id.hasPrefix("x"), "Back-off rows key as x<n>, not m<n>.")
            XCTAssertEqual(row.setCount, 3)
            XCTAssertEqual(row.percentOfTM, 75)
        }

        XCTAssertTrue(Programme.exercises(forSession: 58).filter(\.isBackoff).isEmpty,
                      "The test week replaces the top set, so there is nothing to back off from.")
    }

    /// Exercise ids are the log's addresses. They must be stable and unique per session.
    func testExerciseIDsAreUniqueWithinEverySession() {
        for i in 0..<totalSessions {
            let ids = Programme.exercises(forSession: i).map(\.id)
            XCTAssertEqual(Set(ids).count, ids.count, "duplicate exercise id in session \(i)")
        }
    }

    /// Every session in the twelve weeks prescribes something.
    func testEverySessionPrescribesWork() {
        for i in 0..<totalSessions {
            let sets = Programme.exercises(forSession: i).reduce(0) { $0 + $1.setCount }
            XCTAssertGreaterThan(sets, 0, "session \(i) prescribes nothing")
        }
    }

    // MARK: - Deloads and the taper

    /// The deload after the heaviest block must be at least as deep as the one after the
    /// lightest. Block 2 declared its B/D/E set counts as constants, so week 8 dropped the
    /// percentage and kept every set — a data defect, not a design choice.
    func testWeekEightDeloadsAtLeastAsDeeplyAsWeekFour() {
        func mainSets(week: Int) -> Int {
            ((week - 1) * sessionsPerWeek ..< week * sessionsPerWeek).reduce(0) { total, i in
                total + Programme.exercises(forSession: i)
                    .filter { $0.kind == .main }
                    .reduce(0) { $0 + $1.setCount }
            }
        }
        let block1Drop = 1 - Double(mainSets(week: 4)) / Double(mainSets(week: 3))
        let block2Drop = 1 - Double(mainSets(week: 8)) / Double(mainSets(week: 7))
        XCTAssertGreaterThanOrEqual(block2Drop, block1Drop,
                                    "Week 8 unloads \(block2Drop) against week 4's \(block1Drop).")
        XCTAssertEqual(mainSets(week: 8), mainSets(week: 4),
                       "Both deloads now unload to the same main-lift shape.")
    }

    /// Week 11 is a taper: main-lift volume falls by about half and no top percentage is given
    /// back (Pritchard et al. 2015, Strength Cond J 37:72–83; Travis et al. 2020, Sports 8:125).
    func testWeekElevenTapersVolumeAndKeepsIntensity() {
        func week(_ w: Int) -> [Exercise] {
            ((w - 1) * sessionsPerWeek ..< w * sessionsPerWeek)
                .flatMap { Programme.exercises(forSession: $0) }
        }
        let ten = week(10).filter { $0.kind == .main }
        let eleven = week(11).filter { $0.kind == .main }
        let tenSets = ten.reduce(0) { $0 + $1.setCount }
        let elevenSets = eleven.reduce(0) { $0 + $1.setCount }
        XCTAssertLessThanOrEqual(Double(elevenSets), Double(tenSets) * 0.6,
                                 "Week 11 must cut main-lift volume by at least 40%.")

        XCTAssertEqual(eleven.compactMap(\.percentOfTM).max(), 95,
                       "The 95% top triple survives the taper untouched.")
        XCTAssertTrue(week(11).filter(\.isBackoff).isEmpty,
                      "The back-off work is what the taper spends; the top set is what it protects.")

        // Accessories taper too, by the same one-set trim a deload uses.
        let normal = Programme.exercises(forSession: 45).filter { $0.kind == .accessory }
        let tapered = Programme.exercises(forSession: 50).filter { $0.kind == .accessory }
        XCTAssertEqual(SessionMeta(index: 50).week, 11)
        for (n, t) in zip(normal, tapered) {
            XCTAssertEqual(t.setCount, max(1, n.setCount - 1), "\(n.name) in the taper week")
        }
    }

    // MARK: - Conditioning

    /// Conditioning is a parallel list. If it ever leaks into `exercises(forSession:)` it
    /// starts feeding tonnage, pattern coverage and the coach's fatigue read.
    func testConditioningIsNeverAnExercise() {
        for i in 0..<totalSessions {
            let ids = Set(Programme.exercises(forSession: i).map(\.id))
            for item in Programme.conditioning(forSession: i) {
                XCTAssertFalse(ids.contains(item.id), "conditioning \(item.id) leaked into session \(i)")
            }
        }
        XCTAssertFalse(LoggedSet.conditioned(minutes: 45, work: 300, feel: .hard, at: nil)
            .countsTowardLoad, "A bike ride can never carry load.")
    }

    /// The scheduling rules, which are the deliverable: the hard work attaches to session B
    /// only and never lands inside 24 h of A, C or D (Robineau et al. 2016, JSCR 30:672–683);
    /// deload weeks drop the intervals entirely; the test week carries none at all.
    func testConditioningSchedule() {
        for i in 0..<totalSessions {
            let m = SessionMeta(index: i)
            let items = Programme.conditioning(forSession: i)
            for item in items where item.id == "c1" {
                XCTAssertEqual(m.letter, .b, "intervals attached to session \(m.letter.rawValue)")
                XCTAssertEqual(item.when, .afterSession)
                XCTAssertFalse(m.isEasy, "week \(m.week) is a deload and must carry no intervals")
                XCTAssertFalse(m.isTest, "the test week carries no intervals")
            }
            for item in items where item.id == "c0" {
                XCTAssertEqual(item.when, .restDay)
                XCTAssertTrue([.a, .c].contains(m.letter))
            }
            if m.letter == .d || m.letter == .e {
                XCTAssertTrue(items.isEmpty,
                              "Nothing attaches to D or E — D is the heaviest day and E already " +
                              "carries the swings.")
            }
        }

        func week(_ w: Int) -> [ConditioningItem] {
            ((w - 1) * sessionsPerWeek ..< w * sessionsPerWeek)
                .flatMap { Programme.conditioning(forSession: $0) }
        }
        // Weeks 1–2 build the base before anything hard lands on it.
        XCTAssertTrue(week(1).allSatisfy { $0.id == "c0" })
        XCTAssertTrue(week(2).allSatisfy { $0.id == "c0" })
        XCTAssertEqual(week(1).count, 2, "two Zone-2 pieces, no intervals")
        XCTAssertEqual(week(4).count, 1, "deload weeks keep one easy piece and nothing else")
        XCTAssertEqual(week(8).count, 1)
        XCTAssertEqual(week(12).filter { $0.id == "c1" }.count, 0, "no intervals in the test week")
        XCTAssertEqual(week(12).count, 2, "two easy 25 min pieces, and none within 48 h of a test")
        XCTAssertEqual(week(12).first?.targetMinutes, 25)

        // Hard dose stays under ten minutes of actual work a week — the cheapest insurance
        // against the dose-dependent interference in Wilson et al. 2012 (JSCR 26:2293–2307).
        for w in 1...12 {
            XCTAssertLessThanOrEqual(week(w).filter { $0.id == "c1" }.count, 2,
                                     "week \(w) prescribes more than two interval sessions")
        }
    }

    // MARK: - Load maths

    func testEpleyPassesASingleThrough() {
        XCTAssertEqual(LoadMath.epley1RM(kg: 140, reps: 1), 140, accuracy: 0.001,
                       "A true single must not be inflated.")
        XCTAssertEqual(LoadMath.epley1RM(kg: 120, reps: 5), 140, accuracy: 0.001)
    }

    func testTrainingMaxFrom120x5() {
        let tm = TrainingMax(weightKg: 120, reps: 5)
        XCTAssertEqual(tm.trainingMaxKg, 125.0, "architecture.md §2: TM squat (120×5) → 125.0 kg")
    }

    /// A max cannot exist without a claimed rep range, and an absurd entry can never reach
    /// plates() — the bug the web build had to patch.
    func testTrainingMaxClampsAndRejects() {
        XCTAssertNil(TrainingMax(weightKg: 0, reps: 5).trainingMaxKg)
        XCTAssertNil(TrainingMax(weightKg: 100, reps: 0).trainingMaxKg)
        XCTAssertEqual(TrainingMax(weightKg: 9_000, reps: 99).weightKg, 500)
        XCTAssertEqual(TrainingMax(weightKg: 9_000, reps: 99).reps, 30)
        XCTAssertEqual(TrainingMax(weightKg: -50, reps: -3).weightKg, 0)
    }

    func testTargetWeightAndPlateMaths() throws {
        var log = TrainingLog()
        log.maxes[.squat] = TrainingMax(weightKg: 120, reps: 5)

        let squat = try XCTUnwrap(Programme.exercises(forSession: 0)
            .first { $0.lift == .squat && !$0.isBackoff && !$0.isTestTop })
        let target = try XCTUnwrap(log.targetKg(session: 0, exercise: squat))
        XCTAssertEqual(target, 90.0, "architecture.md §2: target set 1 → 90.0 kg")

        XCTAssertEqual(LoadMath.plates(totalKg: 90), "25 + 10 / side")
        XCTAssertEqual(LoadMath.plates(totalKg: 20), "empty bar")
        XCTAssertEqual(LoadMath.plates(totalKg: 10), "", "Below the bar there is nothing to load.")
    }

    /// Never display a number that was not earned: no training max, no target.
    func testTargetIsNilWithoutATrainingMax() {
        let log = TrainingLog()
        for exercise in Programme.exercises(forSession: 0) where exercise.kind == .main {
            XCTAssertNil(log.targetKg(session: 0, exercise: exercise),
                         "\(exercise.name) invented a weight with no training max behind it")
        }
    }

    func testRampLadder() {
        XCTAssertEqual(LoadMath.rampUp(toKg: 100), "bar × 8 · 45 × 5 · 65 × 3 · 80 × 2")
        XCTAssertEqual(LoadMath.rampUp(toKg: 0), "")
        XCTAssertEqual(LoadMath.rampUp(toKg: 25), "bar × 8, then straight to the work weight",
                       "There is no ladder worth climbing to 25 kg.")
    }

    func testRoundToPlateStaysOnTheGrid() {
        for raw in stride(from: 20.0, through: 260.0, by: 0.3) {
            let snapped = LoadMath.roundToPlate(raw)
            XCTAssertEqual((snapped / 2.5).rounded(), snapped / 2.5, accuracy: 0.0001,
                           "\(raw) snapped to \(snapped), which is off the 2.5 grid")
        }
    }

    func testRestFollowsTheSessionLetter() throws {
        func main(_ i: Int) throws -> Exercise {
            try XCTUnwrap(Programme.exercises(forSession: i).first { $0.kind == .main })
        }
        XCTAssertEqual(LoadMath.restSeconds(session: SessionMeta(index: 0), exercise: try main(0)), 180)  // A
        XCTAssertEqual(LoadMath.restSeconds(session: SessionMeta(index: 1), exercise: try main(1)), 90)   // B
        XCTAssertEqual(LoadMath.restSeconds(session: SessionMeta(index: 3), exercise: try main(3)), 210)  // D
        XCTAssertEqual(LoadMath.restSeconds(session: SessionMeta(index: 4), exercise: try main(4)), 120)  // E

        let accessory = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .accessory })
        XCTAssertEqual(LoadMath.restSeconds(session: SessionMeta(index: 0), exercise: accessory), 90,
                       "Everything that is not a main lift rests 90 s.")
    }

    func testTrimDropsTheTrailingZero() {
        XCTAssertEqual(LoadMath.trim(100), "100")
        XCTAssertEqual(LoadMath.trim(82.5), "82.5")
        XCTAssertEqual(LoadMath.trim(82.50001), "82.5")
    }

    func testSnapDeltaHoldsTheGridAndTheFloor() {
        XCTAssertEqual(LoadMath.snapDelta(-99), -7.5, "The floor is -7.5 kg, always.")
        XCTAssertEqual(LoadMath.snapDelta(-3), -2.5)
        XCTAssertEqual(LoadMath.snapDelta(4.9), 5)
        XCTAssertEqual(LoadMath.snapDelta(0), 0)
    }
}
