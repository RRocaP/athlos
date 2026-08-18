//  StoreTests.swift — Chassis
//
//  Persistence and the store's two promises: a bad read never overwrites a good file, and
//  no logged set is ever lost.

import XCTest
@testable import Chassis

final class StoreTests: XCTestCase {

    private var directory: URL!

    override func setUpWithError() throws {
        directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("ChassisTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        directory = nil
    }

    private func makeLog() throws -> TrainingLog {
        var log = TrainingLog()
        log.cursor = 7
        log.maxes[.squat] = TrainingMax(weightKg: 142.5, reps: 3)
        log.maxes[.dead] = TrainingMax(weightKg: 180, reps: 2)
        let main = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .main })
        log[SetKey(session: 0, exerciseID: main.id, setIndex: 0)] =
            .worked(kg: 100, reps: 5, feel: .grind, at: Date(timeIntervalSince1970: 1_771_354_800))
        let accessory = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .accessory })
        log[SetKey(session: 0, exerciseID: accessory.id, setIndex: 0)] =
            .ticked(at: Date(timeIntervalSince1970: 1_771_354_900))
        log.notes[0] = "Left knee grumbled on set three."
        log.readiness[0] = ReadinessCheck(sleep: .poor, soreness: .normal, otherLoad: .heavy)
        log.sealed[0] = Date(timeIntervalSince1970: 1_771_355_000)
        log.armourHighWater[.men] = .common
        log.revealed[.men] = .common
        log.seenSetRarity = Rarity.none
        return log
    }

    // MARK: - Round trip

    func testRoundTripIsLossless() throws {
        let store = FileTrainingLogStore(directory: directory)
        let original = try makeLog()
        try store.save(original)
        XCTAssertEqual(try store.load(), original)
    }

    /// Nothing saved yet is not an error — it is a fresh log.
    func testMissingFileLoadsAFreshLog() throws {
        let store = FileTrainingLogStore(directory: directory)
        XCTAssertEqual(try store.load(), TrainingLog())
    }

    /// The export is pretty-printed with sorted keys, so it is stable across runs and
    /// readable by a human who opens it in Mail.
    func testExportIsStableAndReadable() throws {
        let store = FileTrainingLogStore(directory: directory)
        let log = try makeLog()
        let first = try store.exportData(log)
        let second = try store.exportData(log)
        XCTAssertEqual(first, second, "Two exports of the same log must be byte-identical.")

        let text = try XCTUnwrap(String(data: first, encoding: .utf8))
        XCTAssertTrue(text.contains("\n"), "The export is pretty-printed.")
        XCTAssertTrue(text.contains("\"squat\""), "Lift keys stay human-readable in the JSON.")
        XCTAssertTrue(text.contains("0-m0-0"), "Set keys stay inspectable in the JSON.")
    }

    // MARK: - Failure behaviour

    /// A decode failure quarantines the bytes *before* anything else, and never overwrites.
    func testCorruptFileIsQuarantinedAndNeverOverwritten() throws {
        let store = FileTrainingLogStore(directory: directory)
        let rubbish = Data("{ this is not the log }".utf8)
        try rubbish.write(to: store.fileURL)

        XCTAssertThrowsError(try store.load()) { error in
            guard case let StoreError.decodeFailed(_, quarantinedAt) = error else {
                return XCTFail("expected decodeFailed, got \(error)")
            }
            guard let quarantinedAt else { return XCTFail("the bytes were not quarantined") }
            XCTAssertTrue(quarantinedAt.lastPathComponent.hasPrefix("log-corrupt-"))
            XCTAssertEqual(try? Data(contentsOf: quarantinedAt), rubbish,
                           "The quarantined copy must be the original bytes, unaltered.")
        }
        XCTAssertEqual(try? Data(contentsOf: store.fileURL), rubbish,
                       "A failed read must leave the original file exactly where it was.")
    }

    /// A save replaces the document atomically, leaving no temp files behind.
    func testSaveLeavesNoTemporaryFilesBehind() throws {
        let store = FileTrainingLogStore(directory: directory)
        try store.save(try makeLog())
        var log = try makeLog()
        log.cursor = 9
        try store.save(log)

        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertEqual(files.filter { $0.hasSuffix(".tmp") }, [])
        XCTAssertEqual(try store.load().cursor, 9)
    }

    // MARK: - The store

    @MainActor
    func testEveryMutationReachesDisk() async throws {
        let store = AppStore(persistence: FileTrainingLogStore(directory: directory))
        let main = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .main })

        store.setMax(.squat, weightKg: 120, reps: 5)
        store.logSet(session: 0, exercise: main, index: 0, kg: 100, reps: 5, feel: .solid)
        store.setNote("felt heavy", session: 0)
        await store.flush()

        let onDisk = try FileTrainingLogStore(directory: directory).load()
        XCTAssertEqual(onDisk.maxes[.squat]?.trainingMaxKg, 125)
        XCTAssertEqual(onDisk.loggedSet(session: 0, exerciseID: main.id, setIndex: 0)?.kg, 100)
        XCTAssertEqual(onDisk.notes[0], "felt heavy")
    }

    /// Sealing advances the cursor exactly one session, and unsealing puts it back.
    @MainActor
    func testSealAdvancesTheCursorAndUnsealReturnsIt() {
        let store = AppStore(persistence: InMemoryTrainingLogStore())
        XCTAssertEqual(store.cursor, 0)
        store.seal(session: 0)
        XCTAssertEqual(store.cursor, 1)
        XCTAssertTrue(store.isSealed(0))
        store.unseal(session: 0)
        XCTAssertEqual(store.cursor, 0)
        XCTAssertFalse(store.isSealed(0))
    }

    /// A stale view must never be able to address a set that does not exist.
    @MainActor
    func testOutOfRangeWritesAreIgnoredRatherThanTrapped() throws {
        let store = AppStore(persistence: InMemoryTrainingLogStore())
        let main = try XCTUnwrap(Programme.exercises(forSession: 0).first { $0.kind == .main })

        store.logSet(session: 0, exercise: main, index: 999, kg: 100, reps: 5, feel: .solid)
        store.logSet(session: -3, exercise: main, index: 0, kg: 100, reps: 5, feel: .solid)
        store.logSet(session: 900, exercise: main, index: 0, kg: 100, reps: 5, feel: .solid)
        XCTAssertTrue(store.log.sets.isEmpty)

        store.setCursor(9_999)
        XCTAssertEqual(store.cursor, totalSessions - 1)
        store.setCursor(-4)
        XCTAssertEqual(store.cursor, 0)
    }

    /// A reveal is diffed against what has been shown, never counted — so un-logging and
    /// re-logging the same milestone cannot announce it twice.
    @MainActor
    func testARevealIsNeverAnnouncedTwice() throws {
        let store = AppStore(persistence: InMemoryTrainingLogStore())
        store.seal(session: 0)

        let first = try XCTUnwrap(store.pendingReveals.first)
        XCTAssertEqual(first, .piece(slot: .men, rarity: .common))

        store.consumeReveal(first)
        XCTAssertFalse(store.pendingReveals.contains(first))

        store.unseal(session: 0)
        store.seal(session: 0)
        XCTAssertFalse(store.pendingReveals.contains(first),
                       "The same piece was announced a second time.")
    }

    /// Nothing derived is ever shown that was not earned from the log.
    @MainActor
    func testNoTargetIsShownWithoutAMax() throws {
        let store = AppStore(persistence: InMemoryTrainingLogStore())
        let main = try XCTUnwrap(store.todayExercises.first { $0.kind == .main })
        XCTAssertNil(store.targetKg(session: 0, exercise: main))
        XCTAssertNil(store.plates(session: 0, exercise: main))
        XCTAssertTrue(store.needsSetup)

        store.setMax(.squat, weightKg: 120, reps: 5)
        XCTAssertFalse(store.needsSetup)
        XCTAssertEqual(store.targetKg(session: 0, exercise: main), 90)
        XCTAssertEqual(store.plates(session: 0, exercise: main), "25 + 10 / side")
    }

    /// A zero max clears the lift rather than storing an unusable one.
    @MainActor
    func testAZeroMaxClearsTheLift() {
        let store = AppStore(persistence: InMemoryTrainingLogStore())
        store.setMax(.squat, weightKg: 120, reps: 5)
        XCTAssertNotNil(store.log.maxes[.squat])
        store.setMax(.squat, weightKg: 0, reps: 5)
        XCTAssertNil(store.log.maxes[.squat])
    }

    @MainActor
    func testResetClearsEverything() async {
        let store = AppStore(persistence: FileTrainingLogStore(directory: directory))
        store.setMax(.squat, weightKg: 120, reps: 5)
        store.seal(session: 0)
        await store.flush()

        store.resetEverything()
        await store.flush()

        XCTAssertEqual(store.log, TrainingLog())
        XCTAssertEqual(store.derived.stats.sealed, 0)
        XCTAssertEqual(store.setRarity, Rarity.none)
    }
}
