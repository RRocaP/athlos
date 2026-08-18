//  AppStore.swift — Chassis
//  The single source of truth. Views read; only this type mutates.
//
//  Three rules this file exists to enforce:
//   1. NO WORKOUT IS EVER LOST. Every mutation goes through `apply`, which writes through to
//      disk. The only delay is a 400 ms coalescing window, and it is force-flushed the moment
//      the scene leaves the foreground. At worst one set is in flight.
//   2. NOTHING IS RECOMPUTED PER FRAME. `derived` is recomputed exactly once per log mutation.
//      `exercises(for:)` is memoised for the run — the programme is static. `loadRead` is the
//      only clock-dependent value and is refreshed on log change, on foreground and on a day
//      boundary, so "days since" cannot flicker mid-scroll.
//   3. NO NUMBER IS EVER SHOWN THAT WAS NOT EARNED. `targetKg` is optional and stays nil
//      without a training max; armour ranks come from `ArmourEvaluator` over real quantities.

import Foundation
import Observation

@Observable @MainActor
public final class AppStore {

    // MARK: - Read-only state

    /// The persisted document. Everything in here was entered by the athlete.
    public private(set) var log: TrainingLog

    /// One pass over the whole log. Recomputed once per mutation, never by a view.
    public private(set) var derived: DerivedMetrics

    /// Everything that needs "now". Deliberately not folded into `derived`.
    public private(set) var loadRead: LoadRead

    /// Current rank per slot, after the high-water rule.
    public private(set) var ranks: [ArmourSlot: Rarity]

    /// The floor of the six — the weakest habit holds the set back.
    public private(set) var setRarity: Rarity

    /// The raw earned quantity behind each slot, for the Forge's affix rows.
    public private(set) var armourMetrics: [ArmourSlot: Double]

    /// Earned but not yet shown. Presented over Train, consumed on acknowledgement.
    public private(set) var pendingReveals: [RevealEvent]

    /// Set when a write failed. The session stays fully usable; Train shows a banner.
    public private(set) var saveFailure: StoreError?

    /// Set when the log on disk could not be read. The bytes were quarantined first, and the
    /// app started on an empty document — the banner carries the quarantine path.
    public private(set) var loadFailure: StoreError?

    /// Ephemeral. Not part of the persisted document.
    public var restTimer = RestTimerState()

    // MARK: - Private

    @ObservationIgnored private let persistence: TrainingLogStore
    @ObservationIgnored private var exerciseCache: [Int: [Exercise]] = [:]
    @ObservationIgnored private var coachCache: [Int: CoachRead] = [:]
    @ObservationIgnored private var saveTask: Task<Void, Never>?
    /// The day `loadRead` was computed for, so a day boundary can invalidate it.
    @ObservationIgnored private var loadReadDay: Date

    // MARK: - Life cycle

    public init(persistence: TrainingLogStore = FileTrainingLogStore()) {
        self.persistence = persistence

        var loaded = TrainingLog()
        var failure: StoreError?
        do {
            loaded = try persistence.load()
        } catch let error as StoreError {
            failure = error
        } catch {
            failure = .decodeFailed(underlying: "\(error)", quarantinedAt: nil)
        }
        // A hand-edited or truncated file must not be able to point the cursor off the programme.
        loaded.cursor = min(totalSessions - 1, max(0, loaded.cursor))

        let now = Date()
        let priorHighWater = loaded.armourHighWater
        let pass = AppStore.recompute(loaded, now: now)
        loaded.armourHighWater = pass.highWater

        self.log = loaded
        self.derived = pass.derived
        self.loadRead = pass.load
        self.ranks = pass.ranks
        self.setRarity = pass.setRarity
        self.armourMetrics = pass.metrics
        self.pendingReveals = pass.reveals
        self.loadFailure = failure
        self.saveFailure = nil
        self.loadReadDay = Calendar.current.startOfDay(for: now)

        // The high-water rule may have advanced a rank on this very launch. Write it down.
        if pass.highWater != priorHighWater { scheduleSave() }
    }

    // MARK: - Derived reads (all cheap; none recompute the log)

    public var cursor: Int { log.cursor }
    public var todayMeta: SessionMeta { SessionMeta(index: log.cursor) }
    public var todayExercises: [Exercise] { exercises(for: log.cursor) }

    /// True until the athlete has entered a max or explicitly skipped the setup.
    public var needsSetup: Bool { !log.hasAnyMax && !log.skippedSetup }

    /// Memoised for the life of the process — the programme is static data.
    public func exercises(for session: Int) -> [Exercise] {
        let index = min(totalSessions - 1, max(0, session))
        if let cached = exerciseCache[index] { return cached }
        let items = Programme.exercises(forSession: index)
        exerciseCache[index] = items
        return items
    }

    /// nil when the lift has no training max. Render the empty state, never a zero.
    public func targetKg(session: Int, exercise: Exercise) -> Double? {
        log.targetKg(session: session, exercise: exercise)
    }

    /// The plate breakdown for a target, or nil when there is no target to break down.
    public func plates(session: Int, exercise: Exercise) -> String? {
        guard let kg = targetKg(session: session, exercise: exercise) else { return nil }
        let text = LoadMath.plates(totalKg: kg)
        return text.isEmpty ? nil : text
    }

    public func loggedSet(session: Int, exercise: Exercise, index: Int) -> LoggedSet? {
        log.loggedSet(session: session, exerciseID: exercise.id, setIndex: index)
    }

    public func progress(session: Int) -> (done: Int, total: Int, fraction: Double) {
        log.progress(session: session)
    }

    public func isSealed(_ session: Int) -> Bool { log.isSealed(session) }

    public func note(for session: Int) -> String { log.notes[session] ?? "" }

    public func readiness(for session: Int) -> ReadinessCheck { log.readiness[session] ?? ReadinessCheck() }

    /// Prescribed rest for one exercise in one session.
    public func restSeconds(session: Int, exercise: Exercise) -> Int {
        LoadMath.restSeconds(session: SessionMeta(index: session), exercise: exercise)
    }

    /// The coach's read. Frozen once `consultCoach` has run, so the numbers on Train never move
    /// under the athlete's hands mid-session; otherwise a memoised live read.
    public func coachRead(for session: Int) -> CoachRead {
        if let frozen = log.coach[session] { return frozen }
        if let cached = coachCache[session] { return cached }
        let read = Coach.read(session: session, log: log, derived: derived, load: loadRead)
        coachCache[session] = read
        return read
    }

    /// Non-nil only once the athlete has actually consulted. Load deltas come from here alone.
    public func frozenCoachRead(for session: Int) -> CoachRead? { log.coach[session] }

    public func verdict(for session: Int) -> Verdict? {
        Coach.verdict(session: session, derived: derived, load: loadRead)
    }

    /// One slot, ready to render. Every number in here came out of the log; the "next" line
    /// and its affix are the model's (`ArmourGoal`), so they know about the arc.
    public func standing(_ slot: ArmourSlot) -> ArmourStanding {
        ArmourStanding(slot: slot, rarity: ranks[slot] ?? .none, metrics: armourMetrics)
    }

    public var standings: [ArmourStanding] { ArmourSlot.allCases.map(standing) }

    // MARK: - Mutations (the complete list)

    /// A main-lift set: weight, reps and how it felt. Out-of-range indices are ignored rather
    /// than trapped — a stale view must never be able to crash the app mid-session.
    public func logSet(session: Int, exercise: Exercise, index: Int,
                       kg: Double, reps: Int, feel: Feel, at date: Date = Date()) {
        guard isAddressable(session: session, exercise: exercise, index: index) else { return }
        apply { log in
            log[SetKey(session: session, exerciseID: exercise.id, setIndex: index)] =
                .worked(kg: max(0, kg), reps: max(0, reps), feel: feel, at: date)
        }
    }

    public func tickAccessory(session: Int, exercise: Exercise, index: Int, at date: Date = Date()) {
        guard isAddressable(session: session, exercise: exercise, index: index) else { return }
        apply { log in
            log[SetKey(session: session, exerciseID: exercise.id, setIndex: index)] = .ticked(at: date)
        }
    }

    /// Conditioning is logged beside the session, never inside it. It moves no weight, gates
    /// no seal, and is invisible to `derived` — that separation is the whole point of it.
    public func conditioning(for session: Int) -> [ConditioningItem] {
        Programme.conditioning(forSession: session)
    }

    public func loggedConditioning(session: Int, itemID: String) -> LoggedSet? {
        log.loggedConditioning(session: session, itemID: itemID)
    }

    public func logConditioning(session: Int, item: ConditioningItem, minutes: Double,
                                work: Double?, feel: Feel, at date: Date = Date()) {
        guard session >= 0, session < totalSessions else { return }
        guard Programme.conditioning(forSession: session).contains(where: { $0.id == item.id }) else { return }
        apply { log in
            log.conditioning[TrainingLog.conditioningKey(session: session, itemID: item.id)] =
                .conditioned(minutes: max(0, minutes), work: work.map { max(0, $0) }, feel: feel, at: date)
        }
    }

    public func clearConditioning(session: Int, itemID: String) {
        apply { log in
            log.conditioning[TrainingLog.conditioningKey(session: session, itemID: itemID)] = nil
        }
    }

    public func clearSet(session: Int, exercise: Exercise, index: Int) {
        apply { log in
            log[SetKey(session: session, exerciseID: exercise.id, setIndex: index)] = nil
        }
    }

    public func setReadiness(_ check: ReadinessCheck, session: Int) {
        apply { log in
            if check.isEmpty { log.readiness[session] = nil } else { log.readiness[session] = check }
        }
    }

    public func setNote(_ text: String, session: Int) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        apply { log in
            if trimmed.isEmpty { log.notes[session] = nil } else { log.notes[session] = trimmed }
        }
    }

    /// Runs the offline read and freezes it against this session. Only a frozen read moves a
    /// prescribed weight.
    public func consultCoach(session: Int) {
        let read = Coach.read(session: session, log: log, derived: derived, load: loadRead)
        apply { log in log.coach[session] = read }
    }

    public func seal(session: Int, at date: Date = Date()) {
        let index = min(totalSessions - 1, max(0, session))
        apply { log in
            log.sealed[index] = date
            if log.cursor <= index { log.cursor = min(totalSessions - 1, index + 1) }
        }
        restTimer.stop()
    }

    public func unseal(session: Int) {
        let index = min(totalSessions - 1, max(0, session))
        apply { log in
            log.sealed[index] = nil
            log.cursor = index
        }
    }

    public func setCursor(_ index: Int) {
        let clamped = min(totalSessions - 1, max(0, index))
        guard clamped != log.cursor else { return }
        apply { log in log.cursor = clamped }
    }

    /// One honest set per lift. A zero clears the max rather than storing an unusable one.
    public func setMax(_ lift: Lift, weightKg: Double, reps: Int) {
        apply { log in
            let entry = TrainingMax(weightKg: weightKg, reps: reps)
            log.maxes[lift] = entry.isUsable ? entry : nil
        }
    }

    /// One entry per day; the latest wins.
    public func recordBodyweight(kg: Double, on date: Date = Date()) {
        guard kg > 0 else { return }
        let day = Calendar.current.startOfDay(for: date)
        apply { log in
            log.bodyweight.removeAll { Calendar.current.isDate($0.date, inSameDayAs: day) }
            log.bodyweight.append(BodyweightEntry(date: date, kg: kg))
            log.bodyweight.sort { $0.date < $1.date }
        }
    }

    /// Marks a reveal as seen so it can never be announced twice.
    public func consumeReveal(_ event: RevealEvent) {
        let currentRanks = ranks
        apply { log in
            switch event {
            case let .piece(slot, rarity):
                log.revealed[slot] = max(log.revealed[slot] ?? .none, rarity)
            case let .set(rarity):
                // The collapsed card stands in for the pieces behind it, so they are seen too.
                log.seenSetRarity = max(log.seenSetRarity, rarity)
                for slot in ArmourSlot.allCases {
                    log.revealed[slot] = max(log.revealed[slot] ?? .none, currentRanks[slot] ?? .none)
                }
            }
        }
    }

    /// Dismisses the maxes gate without entering anything. Everything downstream then renders
    /// its empty state instead of a fabricated weight.
    public func skipSetup() {
        guard !log.skippedSetup else { return }
        apply { log in log.skippedSetup = true }
    }

    public func exportData() throws -> Data { try persistence.exportData(log) }

    /// Destructive, double-confirmed at the call site. Written straight through, not debounced.
    public func resetEverything() {
        apply { log in log = TrainingLog() }
        forceSave()
    }

    // MARK: - Clock and scene

    /// Cheap. Refreshes only the clock-dependent read, and only when the day actually turned or
    /// the app came back to the foreground.
    public func refreshLoadRead(now: Date = Date(), force: Bool = false) {
        let day = Calendar.current.startOfDay(for: now)
        guard force || day != loadReadDay else { return }
        loadReadDay = day
        loadRead = LoadRead.compute(derived, now: now)
        coachCache.removeAll()
    }

    public func sceneBecameActive(now: Date = Date()) {
        refreshLoadRead(now: now, force: true)
    }

    /// Called the instant the scene leaves the foreground. Nothing in flight survives past here.
    public func sceneWillResignActive() {
        forceSave()
    }

    /// Cancels the coalescing window and writes now.
    public func forceSave() {
        saveTask?.cancel()
        saveTask = nil
        let snapshot = log
        Task { await self.write(snapshot) }
    }

    /// For tests and for the export path: waits until the document on disk matches memory.
    public func flush() async {
        saveTask?.cancel()
        saveTask = nil
        await write(log)
    }

    // MARK: - The only write path

    private func apply(_ mutate: (inout TrainingLog) -> Void) {
        var next = log
        mutate(&next)
        next.cursor = min(totalSessions - 1, max(0, next.cursor))
        guard next != log else { return }

        let now = Date()
        let pass = AppStore.recompute(next, now: now)
        next.armourHighWater = pass.highWater

        log = next
        derived = pass.derived
        loadRead = pass.load
        ranks = pass.ranks
        setRarity = pass.setRarity
        armourMetrics = pass.metrics
        pendingReveals = pass.reveals
        loadReadDay = Calendar.current.startOfDay(for: now)
        coachCache.removeAll()

        scheduleSave()
    }

    private struct Pass {
        var derived: DerivedMetrics
        var load: LoadRead
        var ranks: [ArmourSlot: Rarity]
        var highWater: [ArmourSlot: Rarity]
        var setRarity: Rarity
        var metrics: [ArmourSlot: Double]
        var reveals: [RevealEvent]
    }

    /// Pure. Takes a log, returns everything derived from it. No `self`, so `init` can use it.
    private static func recompute(_ log: TrainingLog, now: Date) -> Pass {
        let derived = DerivedMetrics.compute(from: log)
        let load = LoadRead.compute(derived, now: now)
        let metrics = derived.armourMetrics(longestWeekStreak: load.longestWeekStreak)
        let evaluated = ArmourEvaluator.evaluate(metrics: metrics, highWater: log.armourHighWater)
        let setRarity = ArmourEvaluator.setRarity(evaluated.ranks)

        // Diffed per slot against what has actually been shown — never counted. Un-logging and
        // re-logging the same PR therefore cannot re-announce it.
        var reveals: [RevealEvent] = []
        for slot in ArmourSlot.allCases {
            let shown = log.revealed[slot] ?? .none
            let current = evaluated.ranks[slot] ?? .none
            if current > shown { reveals.append(.piece(slot: slot, rarity: current)) }
        }
        if reveals.count > 3 {
            // More than three at once is a set-tier moment, not six cards in a row.
            reveals = [.set(rarity: setRarity)]
        } else if setRarity > log.seenSetRarity {
            reveals.append(.set(rarity: setRarity))
        }

        return Pass(derived: derived, load: load, ranks: evaluated.ranks,
                    highWater: evaluated.highWater, setRarity: setRarity,
                    metrics: metrics, reveals: reveals)
    }

    private func scheduleSave() {
        saveTask?.cancel()
        let snapshot = log
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled, let self else { return }
            await self.write(snapshot)
        }
    }

    /// Encoding and file I/O hop off the main actor so a save never touches a frame.
    private func write(_ snapshot: TrainingLog) async {
        let target = persistence
        let failure: StoreError? = await Task.detached(priority: .utility) {
            do {
                try target.save(snapshot)
                return nil
            } catch let error as StoreError {
                return error
            } catch {
                return StoreError.writeFailed(underlying: "\(error)")
            }
        }.value
        saveFailure = failure
    }

    private func isAddressable(session: Int, exercise: Exercise, index: Int) -> Bool {
        guard session >= 0, session < totalSessions, index >= 0 else { return false }
        guard let match = exercises(for: session).first(where: { $0.id == exercise.id }) else { return false }
        return index < match.setCount
    }
}
