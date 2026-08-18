//  CoachTests.swift — Chassis
//
//  The coach is conservative by construction, and this file is where that claim is checked
//  rather than asserted in a comment. Two properties matter more than any single number:
//  every gate caps every delta at zero or below, and no delta ever leaves the 2.5 kg grid
//  or the [-7.5, ceiling] range.

import XCTest
@testable import Chassis

final class CoachTests: XCTestCase {

    // MARK: - Fixtures

    /// A log with maxes and a run of clean, smooth sets behind every main lift — the state
    /// that would otherwise earn a load increase. Each gate then has to overrule it.
    private func confidentLog(upTo session: Int, feel: Feel = .smooth,
                              dated: Date? = nil) -> TrainingLog {
        var log = TrainingLog()
        for lift in Lift.allCases {
            log.maxes[lift] = TrainingMax(weightKg: 100, reps: 5)
        }
        for i in 0..<session {
            for ex in Programme.exercises(forSession: i)
            where ex.kind == .main && !ex.isBackoff && !ex.isTestTop {
                for k in 0..<ex.setCount {
                    log[SetKey(session: i, exerciseID: ex.id, setIndex: k)] =
                        .worked(kg: 80, reps: ex.repTarget ?? 5, feel: feel, at: dated)
                }
            }
            if let dated { log.sealed[i] = dated }
        }
        return log
    }

    private func read(_ log: TrainingLog, session: Int, now: Date = Date()) -> CoachRead {
        let d = DerivedMetrics.compute(from: log)
        let n = LoadRead.compute(d, now: now)
        return Coach.read(session: session, log: log, derived: d, load: n)
    }

    // MARK: - The estimated max is read, not just the feel

    /// Every set feels smooth, so feel alone would earn the ceiling — but the load behind those
    /// sets is sliding (Epley e1RM down >3% recent-vs-older). The coach must hold, not nudge up.
    /// This is the top-ranked adaptive finding: recentSets used to discard kg/reps entirely.
    func testSmoothFeelButFallingEstimatedMaxHoldsTheLoad() throws {
        var log = TrainingLog()
        for lift in Lift.allCases { log.maxes[lift] = TrainingMax(weightKg: 100, reps: 5) }
        // Squat lives in sessions A and D (indices 0,3,5,8 …). Older work at 85 kg, most recent
        // at 78 kg, all "smooth". Read at 10 = week 3 session A, which prescribes squat.
        for i in 0..<10 {
            for ex in Programme.exercises(forSession: i)
            where ex.kind == .main && !ex.isBackoff && !ex.isTestTop && ex.lift == .squat {
                let kg: Double = i < 5 ? 85 : 78
                for k in 0..<ex.setCount {
                    log[SetKey(session: i, exerciseID: ex.id, setIndex: k)] =
                        .worked(kg: kg, reps: ex.repTarget ?? 5, feel: .smooth, at: nil)
                }
            }
        }
        let advice = try XCTUnwrap(read(log, session: 10).lifts[.squat])
        XCTAssertEqual(advice.delta, 0, "falling e1RM must withhold the increase")
        XCTAssertTrue(advice.note.contains("sliding"), advice.note)
    }

    /// Control: flat load, clean feel → the e1RM gate must NOT fire. Same fixture and session as
    /// the baseline test, so a nudge is still available somewhere and no note says "sliding".
    func testFlatEstimatedMaxDoesNotTriggerTheSlidingGate() {
        let coach = read(confidentLog(upTo: 6), session: 6)
        XCTAssertTrue(coach.lifts.values.contains { $0.delta > 0 })
        XCTAssertFalse(coach.lifts.values.contains { $0.note.contains("sliding") },
                       "flat load must not be read as a falling max")
    }

    // MARK: - The load increase this file exists to suppress

    /// Baseline: clean history, no gate, no drag → the coach nudges up by the lift's ceiling.
    func testCleanHistoryEarnsTheCeilingAndNoMore() {
        let log = confidentLog(upTo: 6)
        let coach = read(log, session: 6)
        XCTAssertFalse(coach.lifts.isEmpty)
        for (lift, advice) in coach.lifts {
            XCTAssertLessThanOrEqual(advice.delta, lift.coachCeiling,
                                     "\(lift) was offered more than its ceiling")
        }
        XCTAssertTrue(coach.lifts.values.contains { $0.delta > 0 },
                      "Clean smooth history with no gate must be able to earn a nudge.")
    }

    // MARK: - The five gates

    /// Test week. Session 55 is week 12.
    func testTestWeekGateForcesEveryDeltaToZeroOrBelow() {
        let coach = read(confidentLog(upTo: 55), session: 55)
        assertNoIncrease(coach, gate: "test")
        XCTAssertTrue(coach.summary.lowercased().contains("test"),
                      "The test-week gate must say so: \(coach.summary)")
    }

    /// Deload week. Session 15 is week 4, the easy week of block 1.
    func testDeloadGateForcesEveryDeltaToZeroOrBelow() {
        XCTAssertTrue(SessionMeta(index: 15).isEasy)
        let coach = read(confidentLog(upTo: 15), session: 15)
        assertNoIncrease(coach, gate: "deload")
    }

    /// Layoff: ten days or more since the last dated session.
    func testLayoffGateForcesEveryDeltaToZeroOrBelow() {
        let long = Date().addingTimeInterval(-14 * 86_400)
        let coach = read(confidentLog(upTo: 6, dated: long), session: 6)
        assertNoIncrease(coach, gate: "layoff")
        XCTAssertEqual(coach.readiness, .red, "Two weeks off is not a green light.")
    }

    /// Three weeks off cuts the lift below zero, not merely to zero.
    func testLongLayoffStartsTheLiftLighter() throws {
        let long = Date().addingTimeInterval(-25 * 86_400)
        let coach = read(confidentLog(upTo: 6, dated: long), session: 6)
        let advice = try XCTUnwrap(coach.lifts.values.first)
        XCTAssertLessThan(advice.delta, 0, "After three weeks off the load comes back down.")
        XCTAssertGreaterThanOrEqual(advice.delta, -7.5)
    }

    /// Spike: a burst of sessions inside seven days.
    func testSpikeGateForcesEveryDeltaToZeroOrBelow() throws {
        var log = TrainingLog()
        for lift in Lift.allCases { log.maxes[lift] = TrainingMax(weightKg: 100, reps: 5) }

        // Twelve sessions in six days, against four weeks of history — an obvious spike.
        let now = Date()
        for i in 0..<24 {
            let date = i < 12 ? now.addingTimeInterval(Double(-i % 6) * 86_400)
                              : now.addingTimeInterval(Double(-8 - i) * 86_400)
            for ex in Programme.exercises(forSession: i)
            where ex.kind == .main && !ex.isBackoff && !ex.isTestTop {
                for k in 0..<ex.setCount {
                    log[SetKey(session: i, exerciseID: ex.id, setIndex: k)] =
                        .worked(kg: 80, reps: ex.repTarget ?? 5, feel: .smooth, at: date)
                }
            }
            log.sealed[i] = date
        }

        let d = DerivedMetrics.compute(from: log)
        let n = LoadRead.compute(d, now: now)
        XCTAssertEqual(n.band, .spiking, "This fixture is meant to spike; band was \(String(describing: n.band))")

        let coach = Coach.read(session: 24, log: log, derived: d, load: n)
        assertNoIncrease(coach, gate: "spike")
        XCTAssertEqual(coach.readiness, .red)
    }

    /// Readiness drag: two bad answers pull the load down on its own, with no gate at all.
    func testDragOfTwoBacksTheLoadOff() throws {
        var log = confidentLog(upTo: 6)
        log.readiness[6] = ReadinessCheck(sleep: .poor, soreness: .beat, otherLoad: .normal)
        let coach = read(log, session: 6)
        XCTAssertEqual(coach.readiness, .red)
        for (_, advice) in coach.lifts {
            XCTAssertLessThanOrEqual(advice.delta, 0, "Came in flat and was still offered more load.")
        }
        XCTAssertTrue(coach.lifts.values.contains { $0.delta == -2.5 })
    }

    // MARK: - The cuts

    /// Missing reps twice inside a block cuts that lift, whatever else the log says.
    func testMissedRepsTwiceInABlockCutsTheLift() throws {
        var log = TrainingLog()
        log.maxes[.squat] = TrainingMax(weightKg: 100, reps: 5)

        var short = 0
        for i in 0..<6 {
            for ex in Programme.exercises(forSession: i)
            where ex.kind == .main && ex.lift == .squat && !ex.isBackoff && !ex.isTestTop {
                guard let want = ex.repTarget else { continue }
                for k in 0..<ex.setCount {
                    // Two sets short of target, the rest clean.
                    let reps = short < 2 ? max(1, want - 2) : want
                    if short < 2 { short += 1 }
                    log[SetKey(session: i, exerciseID: ex.id, setIndex: k)] =
                        .worked(kg: 80, reps: reps, feel: .smooth, at: nil)
                }
            }
        }
        XCTAssertEqual(short, 2, "Fixture must log exactly two short sets.")

        let d = DerivedMetrics.compute(from: log)
        XCTAssertTrue(d.missedLifts(inBlockOf: 6)[.squat] != nil,
                      "Two short sets in five must trigger the cut.")

        let coach = Coach.read(session: 6, log: log, derived: d, load: LoadRead.compute(d))
        if let advice = coach.lifts[.squat] {
            XCTAssertEqual(advice.delta, 0)
            XCTAssertTrue(advice.note.contains("Cut this max"), advice.note)
        }
    }

    /// No history at all: the coach says so instead of guessing.
    func testNoHistoryProducesNoAdjustment() {
        var log = TrainingLog()
        for lift in Lift.allCases { log.maxes[lift] = TrainingMax(weightKg: 100, reps: 5) }
        let coach = read(log, session: 0)
        for (_, advice) in coach.lifts {
            XCTAssertEqual(advice.delta, 0)
            XCTAssertTrue(advice.note.contains("No history"), advice.note)
        }
        XCTAssertEqual(coach.readiness, .green)
        XCTAssertFalse(coach.summary.isEmpty)
    }

    // MARK: - The invariants

    /// Every delta the coach can ever produce, across every session in the programme,
    /// against several histories: on the 2.5 grid, never below -7.5, never above the ceiling.
    func testEveryDeltaStaysOnTheGridAndInRange() {
        let fixtures: [TrainingLog] = [
            confidentLog(upTo: 60, feel: .smooth),
            confidentLog(upTo: 60, feel: .grind),
            confidentLog(upTo: 60, feel: .hard, dated: Date().addingTimeInterval(-30 * 86_400)),
            confidentLog(upTo: 12, feel: .solid, dated: Date())
        ]
        for log in fixtures {
            let d = DerivedMetrics.compute(from: log)
            let n = LoadRead.compute(d)
            for session in 0..<totalSessions {
                let coach = Coach.read(session: session, log: log, derived: d, load: n)
                for (lift, advice) in coach.lifts {
                    XCTAssertEqual((advice.delta / 2.5).rounded(), advice.delta / 2.5, accuracy: 0.0001,
                                   "session \(session) \(lift): \(advice.delta) is off the 2.5 grid")
                    XCTAssertGreaterThanOrEqual(advice.delta, -7.5,
                                                "session \(session) \(lift) fell through the floor")
                    XCTAssertLessThanOrEqual(advice.delta, lift.coachCeiling,
                                             "session \(session) \(lift) exceeded its ceiling")
                    XCTAssertFalse(advice.note.isEmpty, "session \(session) \(lift) gave no reason")
                }
                XCTAssertFalse(coach.summary.isEmpty, "session \(session) produced no summary")
            }
        }
    }

    /// A frozen coach read is what moves a prescribed weight — and it moves it on the grid,
    /// never below 40% of the training max.
    func testTargetHonoursTheFrozenDeltaAndItsFloor() throws {
        var log = TrainingLog()
        log.maxes[.squat] = TrainingMax(weightKg: 120, reps: 5)      // TM 125
        let squat = try XCTUnwrap(Programme.exercises(forSession: 0)
            .first { $0.lift == .squat && !$0.isBackoff && !$0.isTestTop })

        let base = try XCTUnwrap(log.targetKg(session: 0, exercise: squat))
        XCTAssertEqual(base, 90)

        log.coach[0] = CoachRead(readiness: .green, summary: "",
                                 lifts: [.squat: LiftAdvice(delta: -5, note: "")])
        XCTAssertEqual(try XCTUnwrap(log.targetKg(session: 0, exercise: squat)), 85)

        // Absurd deltas are clamped by LiftAdvice itself, then again by targetKg.
        log.coach[0] = CoachRead(readiness: .green, summary: "",
                                 lifts: [.squat: LiftAdvice(delta: -500, note: "")])
        let floored = try XCTUnwrap(log.targetKg(session: 0, exercise: squat))
        XCTAssertEqual(floored, 82.5)
        XCTAssertGreaterThanOrEqual(floored, LoadMath.roundToPlate(125 * 0.4))
    }

    /// The verdict is one line or nothing. Silence is the default on an empty log.
    func testVerdictIsSilentOnAnEmptyLog() {
        let d = DerivedMetrics.compute(from: TrainingLog())
        XCTAssertNil(Coach.verdict(session: 0, derived: d, load: LoadRead.compute(d)))
    }

    /// A long absence is the one thing the verdict always says out loud.
    func testVerdictSpeaksAfterALayoff() throws {
        let log = confidentLog(upTo: 6, dated: Date().addingTimeInterval(-20 * 86_400))
        let d = DerivedMetrics.compute(from: log)
        let verdict = try XCTUnwrap(Coach.verdict(session: 6, derived: d, load: LoadRead.compute(d)))
        XCTAssertEqual(verdict.tone, .warn)
        XCTAssertTrue(verdict.text.contains("days"), verdict.text)
    }

    // MARK: - Shared assertion

    private func assertNoIncrease(_ coach: CoachRead, gate: String,
                                  file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(coach.lifts.isEmpty, "the \(gate) fixture prescribed no main lifts",
                       file: file, line: line)
        for (lift, advice) in coach.lifts {
            XCTAssertLessThanOrEqual(advice.delta, 0,
                                     "the \(gate) gate let \(lift) go up by \(advice.delta)",
                                     file: file, line: line)
            XCTAssertFalse(advice.note.isEmpty,
                           "the \(gate) gate gave \(lift) no reason", file: file, line: line)
        }
    }
}
