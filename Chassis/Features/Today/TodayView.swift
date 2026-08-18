//  TodayView.swift — Chassis · Features/Today
//
//  He lands here and the session is already on screen. No list of sessions, no "pick a
//  workout", no scroll to find out where he is. The letter is the largest glyph in the app,
//  because the one thing he must never have to work out is which of A–E he is on.
//
//  Two rules govern the layout:
//
//  1. The loud button is whatever actually blocks him. Until a training max exists every
//     target on this screen reads "— kg", so setting the maxes IS the session. Beginning
//     anyway stays available, quietly, one line below.
//  2. Below the fold is a standing surface, and every number in it was counted out of the
//     log — sealed sessions, longest week streak, days since the last dated session, and the
//     armour ranks the six real quantities have already bought. Nothing here is modelled,
//     predicted or estimated. A metric with nothing behind it renders an em dash.

import SwiftUI

struct TodayView: View {

    @Environment(AppStore.self) private var store
    @Environment(\.activeTab) private var activeTab
    /// `-openWorkout` pushes straight into the session, so a screenshot harness can reach
    /// the logging loop without a tap. Same affordance as `-startTab` in RootView.
    @State private var goToWorkout = ProcessInfo.processInfo.arguments.contains("-openWorkout")
    @State private var showMaxes = false

    private var index: Int { store.cursor }
    private var meta: SessionMeta { SessionMeta(index: index) }
    private var mains: [Exercise] {
        store.exercises(for: index).filter { $0.kind == .main && !$0.isBackoff }
    }
    private var progress: (done: Int, total: Int, fraction: Double) {
        store.progress(session: index)
    }
    private var hasMaxes: Bool { store.log.hasAnyMax }

    var body: some View {
        NavigationStack {
            ZStack {
                CH.bgBase.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 12) {
                        sessionCard
                        primaryAction
                        if !hasMaxes { beginAnywayLink }
                        if let verdict = store.verdict(for: index) { verdictChip(verdict) }
                        standingCard
                        footer
                    }
                    .padding(16)
                }
        .contentMargins(.bottom, 96, for: .scrollContent)   // clear the floating tab bar
            }
            .navigationTitle("Chassis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .navigationDestination(isPresented: $goToWorkout) {
                WorkoutView(sessionIndex: index)
            }
            .sheet(isPresented: $showMaxes) { TrainingMaxSheet() }
        }
        // The reward layer's only hook into the loop. Gated on *not* being in the workout,
        // so a threshold crossed mid-session waits in the queue instead of taking the screen
        // away from a live set row. Coming back from a seal is exactly when it fires.
        .revealQueue(isActive: activeTab == .train && !goToWorkout)
    }

    // MARK: The session

    private var sessionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 16) {
                Text(meta.letter.rawValue)
                    .font(.chassisHero)
                    .tracking(-1.5)
                    .foregroundStyle(CH.accent)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .accessibilityLabel("Session \(meta.letter.rawValue)")

                VStack(alignment: .leading, spacing: 4) {
                    Text(meta.template.name)
                        .font(.chassisTitle)
                        .foregroundStyle(CH.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Session \(index + 1) of \(totalSessions) · week \(meta.week) · \(meta.block.name)")
                        .font(.chassisCaption)
                        .monospacedDigit()
                        .foregroundStyle(CH.textTertiary)
                    if meta.isTest {
                        badge("Test week", CH.warning)
                    } else if meta.isEasy {
                        badge("Lighter week", CH.info)
                    }
                }
                Spacer(minLength: 0)
            }

            Divider().overlay(CH.separator)

            VStack(spacing: 8) {
                ForEach(mains) { exercise in
                    mainLine(exercise)
                }
            }

            Text(meta.template.tagline)
                .font(.chassisCallout)
                .lineSpacing(3)
                .foregroundStyle(CH.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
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
    }

    private func mainLine(_ exercise: Exercise) -> some View {
        let kg = store.targetKg(session: index, exercise: exercise)
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(exercise.name)
                .font(.chassisBody)
                .foregroundStyle(CH.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 8)
            Text("\(exercise.setCount) × \(exercise.repText)")
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textTertiary)
            Text(kg.map { "\(LoadMath.trim($0)) kg" } ?? "— kg")
                .font(.chassisNumber)
                .foregroundStyle(kg == nil ? CH.textTertiary : CH.textPrimary)
                .frame(minWidth: 88, alignment: .trailing)
        }
        .frame(minHeight: 32)
        .accessibilityElement(children: .combine)
    }

    private func badge(_ text: String, _ tint: Color) -> some View {
        Text(text)
            .font(.chassisLabelCaps)
            .tracking(0.7)
            .textCase(.uppercase)
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background {
                Capsule(style: .continuous).strokeBorder(tint.opacity(0.55), lineWidth: 1)
            }
            .padding(.top, 2)
    }

    // MARK: The one way in

    /// Whatever is actually in the way gets the lime capsule. With no training max, every
    /// load on this screen is "— kg" and the session cannot be run as written, so the maxes
    /// sheet is the session.
    private var primaryAction: some View {
        Button {
            Feedback.logged()
            if hasMaxes { goToWorkout = true } else { showMaxes = true }
        } label: {
            HStack(spacing: 8) {
                Text(primaryTitle)
                    .font(.chassisLabelCaps)
                    .tracking(0.7)
                    .textCase(.uppercase)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .bold))
            }
            .foregroundStyle(CH.onAccent)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                Capsule(style: .continuous).fill(CH.accent)
            }
        }
        .buttonStyle(LoopPressStyle())
        .accessibilityHint(primaryHint)
    }

    private var primaryTitle: String {
        guard hasMaxes else { return "Set your training maxes" }
        return progress.done > 0
            ? "Continue session \(meta.letter.rawValue)"
            : "Begin session \(meta.letter.rawValue)"
    }

    private var primaryHint: String {
        guard hasMaxes else { return "Every load on this screen is worked out from them" }
        return progress.done > 0
            ? "\(progress.done) of \(progress.total) sets already logged"
            : "Opens today's session"
    }

    /// The escape hatch, deliberately quiet. Loads render "— kg" and he types his own.
    private var beginAnywayLink: some View {
        Button {
            Feedback.notch()
            goToWorkout = true
        } label: {
            Text("Begin session \(meta.letter.rawValue) without them")
                .font(.chassisCallout)
                .foregroundStyle(CH.textTertiary)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(LoopPressStyle())
        .accessibilityHint("Targets stay blank until you set a training max")
    }

    private func verdictChip(_ verdict: Verdict) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: verdict.tone == .warn
                  ? "exclamationmark.triangle.fill" : "figure.martial.arts")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(verdict.tone == .warn ? CH.warning : CH.textSecondary)
            Text(verdict.text)
                .font(.chassisCallout)
                .lineSpacing(3)
                .foregroundStyle(CH.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CH.bgElevated)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Standing — the reason to come back

    /// Four counted facts, no estimates: the set rank (floor of six slots), sealed sessions
    /// out of sixty, longest week streak, days since the last dated session, and the single
    /// nearest armour threshold. Every value comes from `DerivedMetrics` / `LoadRead`.
    /// "Best streak" is `longestWeekStreak` — the same quantity the thigh guards rank on, so
    /// the two screens can never disagree about it.
    private var standingCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Standing")
                    .font(.chassisLabelCaps)
                    .tracking(0.7)
                    .textCase(.uppercase)
                    .foregroundStyle(CH.textTertiary)
                Spacer(minLength: 8)
                Text(store.setRarity.lootLabel ?? "Unforged")
                    .font(.chassisLabel)
                    .foregroundStyle(store.setRarity == .none
                                     ? CH.textTertiary : CH.rarity(store.setRarity))
            }

            pips

            HStack(alignment: .top, spacing: 12) {
                ChassisStatTile(label: "Sealed",
                                value: sealed > 0 ? "\(sealed)" : nil,
                                unit: "of \(totalSessions)")
                ChassisStatTile(label: "Best streak",
                                value: streak > 0 ? "\(streak)" : nil,
                                unit: streak == 1 ? "week" : "weeks")
                ChassisStatTile(label: "Last session",
                                value: daysSinceLast.map { "\($0)" },
                                unit: daysSinceLast == 1 ? "day ago" : "days ago")
            }

            ChassisProgressRail(fraction: Double(sealed) / Double(totalSessions))

            if let unlock = nextUnlock {
                HStack(spacing: 8) {
                    Image(systemName: "shield.lefthalf.filled")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(CH.textTertiary)
                    Text(unlock)
                        .font(.chassisCallout)
                        .foregroundStyle(CH.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .accessibilityElement(children: .combine)
            }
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
    }

    /// Six slots, in the order they sit on the body. Colour is the rank the slot has earned;
    /// an unforged slot is a hollow outline, not a filled one.
    private var pips: some View {
        HStack(spacing: 6) {
            ForEach(ArmourSlot.allCases) { slot in
                let rank = store.ranks[slot] ?? .none
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(rank == .none ? Color.clear : CH.rarity(rank))
                    .overlay {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .strokeBorder(rank == .none ? CH.separator : .clear, lineWidth: 1)
                    }
                    .frame(height: 6)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pipsLabel)
    }

    private var pipsLabel: String {
        let forged = ArmourSlot.allCases.filter { (store.ranks[$0] ?? .none) != .none }.count
        return "\(forged) of \(ArmourSlot.allCases.count) armour pieces forged"
    }

    private var sealed: Int { store.derived.stats.sealed }
    private var streak: Int { store.loadRead.longestWeekStreak }
    private var daysSinceLast: Int? { store.loadRead.daysSinceLast }

    /// The slot closest to its own next threshold, by share of the way there. Ties resolve in
    /// slot order. Nil only when all six are legendary.
    private var nextUnlock: String? {
        store.standings
            .compactMap { standing -> (Double, String)? in
                guard let line = standing.nextLine,
                      let next = standing.rarity.next,
                      let threshold = standing.piece.threshold(for: next), threshold > 0
                else { return nil }
                return (min(standing.value / threshold, 1), line)
            }
            .max { $0.0 < $1.0 }?
            .1
    }

    // MARK: Below the fold

    private var footer: some View {
        VStack(alignment: .leading, spacing: 12) {
            if progress.done > 0 {
                Text("\(progress.done) of \(progress.total) sets logged")
                    .font(.chassisNumberSmall)
                    .foregroundStyle(CH.textTertiary)
            }

            if index + 1 < totalSessions {
                let next = SessionMeta(index: index + 1)
                Text("Next: \(next.letter.rawValue) · \(next.template.name)")
                    .font(.chassisCaption)
                    .foregroundStyle(CH.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Compatibility name. `RootView` may address this tab as either `TodayView` or `TrainView`;
/// both resolve to the same screen, so the tab wiring cannot miss.
struct TrainView: View {
    var body: some View { TodayView() }
}
