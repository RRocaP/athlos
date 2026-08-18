//  WorkoutView.swift — Chassis · Features/Workout
//
//  The screen the app exists for. Order, top to bottom, and nothing else gets in:
//    1. Nav bar — "A · Heavy", week and block underneath, ⓘ trailing.
//       A 2 pt accent rule pinned under it: the fraction of sets logged.
//    2. Coach read, if one was frozen for this session. One line, no essay.
//    3. Warm-up ladder for the first main lift. Disappears the moment a set is logged —
//       it is scaffolding, not content.
//    4. Exercise section: name, prescription, an ellipsis menu holding the cue and the
//       substitution. Then the set rows, 4 pt apart.
//    5. Finish.
//  The rest timer floats above all of it and never blocks.
//
//  `List` rather than `ScrollView`/`LazyVStack`: it buys native scroll physics, pinned
//  section headers, free `swipeActions` (the undo) and correct keyboard avoidance.
//  Prose — block notes, placement, coaching essays — lives behind the ⓘ button.

import SwiftUI

struct WorkoutView: View {

    let sessionIndex: Int

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var timer = RestTimer()

    @State private var expandedKey: String?
    @State private var expansion: RowExpansion = .none
    @State private var keypadKey: SetKey?
    @State private var keypadStart: Double = barWeightKg
    @State private var showKeypad = false
    @State private var showBrief = false
    /// Keypad results for rows that are not logged yet — handed to the row as its new target.
    @State private var pendingKg: [String: Double] = [:]

    private var meta: SessionMeta { SessionMeta(index: sessionIndex) }
    private var exercises: [Exercise] { store.exercises(for: sessionIndex) }
    /// Never folded into `exercises` — conditioning is logged beside the session, not in it.
    private var conditioning: [ConditioningItem] { store.conditioning(for: sessionIndex) }
    private var progress: (done: Int, total: Int, fraction: Double) {
        store.progress(session: sessionIndex)
    }

    // MARK: Body

    var body: some View {
        ZStack(alignment: .bottom) {
            CH.bgBase.ignoresSafeArea()

            ScrollViewReader { proxy in
                List {
                    if let read = store.log.coach[sessionIndex] {
                        CoachStrip(read: read)
                            .plainRow(top: 12, bottom: 4)
                    }

                    if progress.done == 0,
                       let first = exercises.first(where: { $0.kind == .main }),
                       let kg = store.targetKg(session: sessionIndex, exercise: first) {
                        warmUp(toKg: kg)
                            .plainRow(top: 8, bottom: 4)
                    }

                    ForEach(exercises) { exercise in
                        Section {
                            if exercise.kind == .main {
                                mainRows(exercise)
                            } else {
                                accessoryStrip(exercise)
                            }
                        } header: {
                            header(exercise)
                        }
                    }

                    ForEach(conditioning) { item in
                        ConditioningCard(
                            item: item,
                            logged: store.loggedConditioning(session: sessionIndex, itemID: item.id),
                            onLog: { feel in
                                store.logConditioning(session: sessionIndex, item: item,
                                                      minutes: item.targetMinutes, work: nil, feel: feel)
                            },
                            onWork: { work in
                                let existing = store.loggedConditioning(session: sessionIndex, itemID: item.id)
                                store.logConditioning(session: sessionIndex, item: item,
                                                      minutes: existing?.minutes ?? item.targetMinutes,
                                                      work: work, feel: existing?.feel ?? .solid)
                            },
                            onClear: { store.clearConditioning(session: sessionIndex, itemID: item.id) })
                        .plainRow(top: 12, bottom: 4)
                    }

                    finish.plainRow(top: 24, bottom: 140)
                }
                .listStyle(.plain)
                .listSectionSpacing(.custom(16))
                .scrollContentBackground(.hidden)
                .contentMargins(.bottom, 96, for: .scrollContent)   // last exercise clears the floating tab bar
                .scrollDismissesKeyboard(.immediately)
                .onChange(of: lastLoggedKey) { _, key in
                    guard let key, let next = nextUnlogged(after: key) else { return }
                    withAnimation(.smooth(duration: 0.35)) {
                        proxy.scrollTo(next, anchor: .center)
                    }
                }
            }
        }
        // The timer lives in the bottom safe-area inset, so it stacks ABOVE the floating tab
        // bar and pushes list content up instead of covering it. A ZStack overlay sat on the bar.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if timer.isRunning {
                RestTimerBar(timer: timer)
                    .padding(.horizontal, Space.m)
                    .padding(.bottom, 4)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy(duration: 0.25), value: timer.isRunning)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { titleBlock }
            ToolbarItem(placement: .topBarTrailing) {
                Button { showBrief = true } label: {
                    Image(systemName: "info.circle")
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .tint(CH.accent)
                .accessibilityLabel("What this session is for")
            }
        }
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .safeAreaInset(edge: .top, spacing: 0) { progressRule }
        .sheet(isPresented: $showBrief) { SessionBriefSheet(meta: meta) }
        .sheet(isPresented: $showKeypad) {
            WeightPad(startKg: keypadStart) { kg in
                guard let key = keypadKey else { return }
                commitKeypad(kg, for: key)
            }
        }
        // Notification authorisation is NOT requested here. A system alert over an empty
        // session interrupts the loop before a set has been logged and asks for something
        // not yet needed; RestTimer asks the first time a rest actually starts.
        .onAppear { Feedback.warm() }
        .onDisappear { timer.stop() }
        .onChange(of: scenePhase) { _, phase in
            timer.scenePhaseChanged(active: phase == .active)
        }
    }

    // MARK: Nav furniture

    private var titleBlock: some View {
        VStack(spacing: 0) {
            Text("\(meta.letter.rawValue) · \(meta.template.name)")
                .font(.chassisHeadline)
                .foregroundStyle(CH.textPrimary)
            Text(subtitle)
                .font(.chassisCaption)
                .foregroundStyle(CH.textTertiary)
        }
        .accessibilityElement(children: .combine)
    }

    private var subtitle: String {
        var s = "Week \(meta.week) · \(meta.block.name)"
        if meta.isTest { s += " · test" } else if meta.isEasy { s += " · lighter" }
        return s
    }

    private var progressRule: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle().fill(CH.separator)
                Rectangle().fill(CH.accent)
                    .frame(width: geo.size.width * progress.fraction)
                    .animation(.snappy(duration: 0.22), value: progress.done)
            }
        }
        .frame(height: 2)
        .accessibilityHidden(true)
    }

    // MARK: Sections

    private func header(_ exercise: Exercise) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(.chassisTitle)
                    .foregroundStyle(CH.textPrimary)
                    .textCase(nil)
                    .fixedSize(horizontal: false, vertical: true)
                Text(prescription(exercise))
                    .font(.chassisLabel)
                    .tracking(0.4)
                    .foregroundStyle(CH.textTertiary)
                    .textCase(nil)
            }
            Spacer(minLength: 8)
            if exercise.cue != nil || exercise.substitution != nil {
                Menu {
                    if let cue = exercise.cue {
                        Section("Cue") { Text(cue) }
                    }
                    if let sub = exercise.substitution {
                        Section("If the kit is taken") { Text(sub) }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(CH.textTertiary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("Notes for \(exercise.name)")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .listRowInsets(EdgeInsets())
        .background(CH.bgBase)
    }

    private func prescription(_ exercise: Exercise) -> String {
        if exercise.isTestTop { return "1 × 3 · work up to a hard triple" }
        var parts = ["\(exercise.setCount) × \(exercise.repText)"]
        if exercise.kind == .main {
            if let kg = store.targetKg(session: sessionIndex, exercise: exercise) {
                parts.append("\(LoadMath.trim(kg)) kg")
            } else {
                parts.append("no training max")
            }
            if let pct = exercise.percentOfTM { parts.append("\(Int(pct.rounded()))%") }
        }
        if exercise.isBackoff { parts.append("back-off") }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func mainRows(_ exercise: Exercise) -> some View {
        ForEach(0..<exercise.setCount, id: \.self) { index in
            let key = SetKey(session: sessionIndex, exerciseID: exercise.id, setIndex: index)
            setRow(exercise, index, key)
                .id(key.storageKey)
                .plainRow(top: 4, bottom: 4)
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    if store.log[key] != nil {
                        Button(role: .destructive) {
                            Feedback.undone()
                            clear(key)
                        } label: {
                            Label("Clear", systemImage: "arrow.uturn.backward")
                        }
                    }
                }
        }
    }

    private func setRow(_ exercise: Exercise, _ index: Int, _ key: SetKey) -> some View {
        let logged = store.log[key]
        let previous = exercise.lift
            .flatMap { store.log.lastWorkingSet(before: sessionIndex, lift: $0) }
            .map { PreviousSet(kg: $0.kg, reps: $0.reps, feel: $0.feel) }

        return SetRowView(
            number: index + 1,
            exercise: exercise,
            targetKg: pendingKg[key.storageKey] ?? store.targetKg(session: sessionIndex, exercise: exercise),
            targetReps: exercise.repTarget ?? logged?.reps ?? previous?.reps ?? 5,
            previous: previous,
            logged: logged,
            expansion: expandedKey == key.storageKey ? expansion : .none,
            onLog: { kg, reps in
                let wasLogged = store.log[key] != nil
                let feel = store.log[key]?.feel ?? .solid
                store.logSet(session: sessionIndex, exercise: exercise, index: index,
                             kg: kg, reps: reps, feel: feel)
                pendingKg[key.storageKey] = nil
                guard !wasLogged else { return }
                lastLoggedKey = key.storageKey
                expandedKey = key.storageKey
                expansion = .feel
                timer.start(seconds: LoadMath.restSeconds(session: meta, exercise: exercise),
                            label: "\(exercise.name) · set \(index + 1)")
            },
            onFeel: { feel in
                guard let set = store.log[key], let kg = set.kg, let reps = set.reps else { return }
                store.logSet(session: sessionIndex, exercise: exercise, index: index,
                             kg: kg, reps: reps, feel: feel)
                if expandedKey == key.storageKey { expansion = .none }
            },
            onClear: { clear(key) },
            onOpenTuner: { expandedKey = key.storageKey; expansion = .tuner },
            onCollapse: { expansion = .none },
            onOpenFeel: { expandedKey = key.storageKey; expansion = .feel },
            onKeypad: { start in
                keypadStart = start
                keypadKey = key
                showKeypad = true
            })
    }

    @ViewBuilder
    private func accessoryStrip(_ exercise: Exercise) -> some View {
        AccessoryRowView(
            exercise: exercise,
            done: (0..<exercise.setCount).map { store.log[SetKey(session: sessionIndex, exerciseID: exercise.id, setIndex: $0)] != nil },
            onTick: { index in
                store.tickAccessory(session: sessionIndex, exercise: exercise, index: index)
                lastLoggedKey = SetKey(session: sessionIndex, exerciseID: exercise.id, setIndex: index).storageKey
                timer.start(seconds: LoadMath.restSeconds(session: meta, exercise: exercise),
                            label: "\(exercise.name) · set \(index + 1)")
            },
            onClear: { index in
                store.clearSet(session: sessionIndex, exercise: exercise, index: index)
            })
        .id("acc-\(exercise.id)")
        .plainRow(top: 4, bottom: 4)
    }

    // MARK: Warm-up

    private func warmUp(toKg kg: Double) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(CH.textTertiary)   // chrome, not a rarity: keep blue for loot
            Text(LoadMath.rampUp(toKg: kg))
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textSecondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CH.bgElevated)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Warm-up: \(LoadMath.rampUp(toKg: kg))")
    }

    // MARK: Finish

    private var mainSetsComplete: Bool {
        for exercise in exercises where exercise.kind == .main {
            for index in 0..<exercise.setCount {
                if store.log[SetKey(session: sessionIndex, exerciseID: exercise.id, setIndex: index)] == nil {
                    return false
                }
            }
        }
        return true
    }

    private var finish: some View {
        VStack(spacing: 12) {
            Text("\(progress.done) of \(progress.total) sets logged")
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textTertiary)

            Button {
                Feedback.sealed()
                timer.stop()
                store.seal(session: sessionIndex)
                dismiss()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "seal.fill")
                        .font(.system(size: 15, weight: .semibold))
                    Text(mainSetsComplete ? "Seal the session" : "Finish early")
                        .font(.chassisLabelCaps)
                        .tracking(0.7)
                        .textCase(.uppercase)
                }
                .foregroundStyle(sealTint)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background {
                    Capsule(style: .continuous)
                        .fill(mainSetsComplete ? CH.accent : CH.bgRaised)
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(mainSetsComplete ? Color.clear : CH.stroke, lineWidth: 1)
                }
            }
            .buttonStyle(LoopPressStyle())
            .disabled(progress.done == 0)

            Text(Copy.Footer.train)
                .font(.chassisCaption)
                .foregroundStyle(CH.textTertiary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    private var sealTint: Color {
        if progress.done == 0 { return CH.textTertiary }
        return mainSetsComplete ? CH.onAccent : CH.textPrimary
    }

    // MARK: Plumbing

    @State private var lastLoggedKey: String?

    private func clear(_ key: SetKey) {
        guard let exercise = exercises.first(where: { $0.id == key.exerciseID }) else { return }
        store.clearSet(session: sessionIndex, exercise: exercise, index: key.setIndex)
        pendingKg[key.storageKey] = nil
        if expandedKey == key.storageKey { expansion = .none; expandedKey = nil }
    }

    private func commitKeypad(_ kg: Double, for key: SetKey) {
        guard let exercise = exercises.first(where: { $0.id == key.exerciseID }) else { return }
        if let set = store.log[key], let reps = set.reps {
            store.logSet(session: sessionIndex, exercise: exercise, index: key.setIndex,
                         kg: kg, reps: reps, feel: set.feel ?? .solid)
        } else {
            pendingKg[key.storageKey] = kg
        }
    }

    /// The next unlogged set after the one just logged, so the list lands on the work rather
    /// than on the past. Returns nil at the end of the session — nothing scrolls.
    private func nextUnlogged(after storageKey: String) -> String? {
        var seen = false
        for exercise in exercises {
            for index in 0..<exercise.setCount {
                let key = SetKey(session: sessionIndex, exerciseID: exercise.id, setIndex: index)
                if key.storageKey == storageKey { seen = true; continue }
                guard seen else { continue }
                if store.log[key] == nil {
                    return exercise.kind == .main ? key.storageKey : "acc-\(exercise.id)"
                }
            }
        }
        return nil
    }
}

// MARK: - The coach's read, in one line

/// Never prose on this screen. The full read is one sentence, already written by the port —
/// the icon carries the verdict and the words carry the reason.
private struct CoachStrip: View {
    let read: CoachRead

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
            Text(read.summary)
                .font(.chassisBody)
                .lineSpacing(3)
                .foregroundStyle(CH.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(CH.bgCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(CH.separator, lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    private var symbol: String {
        switch read.readiness {
        case .green: return "checkmark.circle.fill"
        case .amber: return "exclamationmark.triangle.fill"
        case .red:   return "exclamationmark.octagon.fill"
        }
    }

    private var tint: Color {
        switch read.readiness {
        case .green: return CH.accent
        case .amber: return CH.warning
        case .red:   return CH.danger
        }
    }
}

// MARK: - List row hygiene

private extension View {
    /// A `List` row that carries no list chrome — the card is the row.
    func plainRow(top: CGFloat, bottom: CGFloat) -> some View {
        listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
    }
}
