//  SetRowView.swift — Chassis · Features/Workout
//
//  The row the whole app exists for.
//
//  It is ONE LINE: index, the numbers, the confirm button. Everything optional — the tuner and
//  the feel strip — opens *inside* this row, one at a time, so nothing above or below it ever
//  moves. Prefilled from the prescription, so the common case is one tap.
//
//  Width budget at 393 pt (the tight case; the 17 Pro Max is 440 and only widens the numbers):
//      393 − 32 screen margin − 32 card padding = 329 pt usable
//      20 index · 8 · 92 weight · 4 kg · 8 · 60 reps · 4 reps · flex · 44 confirm
//  Nothing tappable is under 44 pt. Every figure is tabular.

import SwiftUI

enum RowExpansion: Equatable { case none, tuner, feel }

/// What actually happened last time on this lift. The StrongLifts affordance that matters,
/// and it costs no extra height because it lives on the row's own second line.
struct PreviousSet: Equatable {
    let kg: Double
    let reps: Int
    let feel: Feel
}

struct SetRowView: View {

    let number: Int
    let exercise: Exercise
    let targetKg: Double?
    let targetReps: Int
    let previous: PreviousSet?
    let logged: LoggedSet?
    let expansion: RowExpansion

    var onLog: (Double, Int) -> Void
    var onFeel: (Feel) -> Void
    var onClear: () -> Void
    var onOpenTuner: () -> Void
    var onCollapse: () -> Void
    var onOpenFeel: () -> Void
    var onKeypad: (Double) -> Void

    @State private var draftKg: Double = 0
    @State private var draftReps: Int = 0
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .body) private var lineHeight: CGFloat = 56

    private var isLogged: Bool { logged != nil }
    private var stacked: Bool { typeSize >= .accessibility1 }

    /// The number the row is currently showing. A logged set shows what was done, never a target.
    private var shownKg: Double { logged?.kg ?? draftKg }
    private var shownReps: Int { logged?.reps ?? draftReps }
    private var shownFeel: Feel? { logged?.feel }

    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            line
            if expansion == .tuner {
                tuner.transition(.opacity.combined(with: .move(edge: .top)))
            }
            if expansion == .feel, isLogged {
                feelStrip.transition(.opacity)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(expansion == .none ? CH.bgCard : CH.bgRaised)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isLogged ? CH.accent.opacity(0.45) : CH.separator,
                              lineWidth: isLogged ? 1.5 : 1)
        }
        .animation(.snappy(duration: 0.22), value: expansion)
        .animation(.snappy(duration: 0.22), value: logged)
        .onAppear(perform: seed)
        .onChange(of: targetKg) { _, _ in seed() }
        .onChange(of: logged) { _, _ in seed() }
    }

    // MARK: The one line

    private var line: some View {
        HStack(alignment: .center, spacing: 8) {
            if isLogged, let f = shownFeel {
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(CH.feel(f.severity))
                    .frame(width: 3, height: 32)
                    .accessibilityHidden(true)
            }

            Text("\(number)")
                .font(.chassisCaption)
                .monospacedDigit()
                .foregroundStyle(isLogged ? CH.accent : CH.textTertiary)
                .frame(width: 20, alignment: .center)
                .accessibilityHidden(true)

            numbersBlock

            Spacer(minLength: 4)

            if !stacked { feelWord }

            confirm
        }
        .frame(minHeight: lineHeight)
    }

    /// The whole numbers area is one button. Tapping it opens the tuner in place —
    /// on a logged row too, because editing is the same gesture as entering.
    private var numbersBlock: some View {
        Button {
            Feedback.warm()
            expansion == .tuner ? onCollapse() : onOpenTuner()
        } label: {
            VStack(alignment: .leading, spacing: 1) {
                if stacked {
                    VStack(alignment: .leading, spacing: 2) { figures }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 4) { figures }
                }
                Text(subline)
                    .font(.chassisCaption)
                    .foregroundStyle(CH.textTertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenValue)
        .accessibilityHint("Adjust weight or reps")
    }

    @ViewBuilder
    private var figures: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(kgText)
                .font(.chassisNumber)
                .foregroundStyle(targetKg == nil && !isLogged ? CH.textTertiary : CH.textPrimary)
            Text("kg")
                .font(.chassisCaption)
                .foregroundStyle(CH.textTertiary)
        }
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text("×")
                .font(.chassisCaption)
                .foregroundStyle(CH.textQuaternary)
                .accessibilityHidden(true)
            Text("\(shownReps)")
                .font(.chassisNumber)
                .foregroundStyle(CH.textPrimary)
            Text("reps")
                .font(.chassisCaption)
                .foregroundStyle(CH.textTertiary)
        }
    }

    /// The recorded word, tappable to reopen the strip. It sits outside the numbers button —
    /// a button inside another button's label does not reliably receive the tap.
    @ViewBuilder
    private var feelWord: some View {
        if isLogged, let f = shownFeel {
            Button {
                Feedback.feel()
                onOpenFeel()
            } label: {
                Text(f.label)
                    .font(.chassisLabelCaps)
                    .tracking(0.7)
                    .textCase(.uppercase)
                    .foregroundStyle(CH.feel(f.severity))
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("felt \(f.label), change it")
        }
    }

    private var kgText: String {
        if let kg = logged?.kg { return LoadMath.trim(kg) }
        if draftKg > 0 { return LoadMath.trim(draftKg) }
        return "—"                     // never a zero, never a guess
    }

    /// Fallback ladder: what was logged → what happened last time → why there is no number →
    /// what percentage this set is asking for.
    private var subline: String {
        if let set = logged {
            if let f = set.feel { return "logged · \(f.label)" }
            return "logged"
        }
        if let p = previous {
            return "last \(LoadMath.trim(p.kg)) × \(p.reps) · \(p.feel.label)"
        }
        if exercise.isTestTop { return "work up to a hard triple" }
        if targetKg == nil { return "no training max yet" }
        if let pct = exercise.percentOfTM { return "target \(Int(pct.rounded()))%" }
        return exercise.repText
    }

    private var spokenValue: String {
        isLogged
            ? "Set \(number), logged \(kgText) kilos for \(shownReps) reps"
            : "Set \(number), target \(kgText) kilos for \(shownReps) reps"
    }

    // MARK: Confirm, and undo without a dialog

    private var confirm: some View {
        Button {
            if isLogged {
                Feedback.undone()
                onClear()
            } else {
                Feedback.logged()
                onLog(draftKg, draftReps)
            }
        } label: {
            ZStack {
                Circle()
                    .fill(isLogged ? CH.accent : Color.clear)
                Circle()
                    .strokeBorder(isLogged ? Color.clear : CH.stroke, lineWidth: 1.5)
                Image(systemName: "checkmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(isLogged ? CH.onAccent : CH.textSecondary)
            }
            .frame(width: 44, height: 44)
        }
        .buttonStyle(LoopPressStyle())
        .disabled(!isLogged && draftKg <= 0)
        .accessibilityLabel(isLogged ? "Undo set \(number)" : "Log set \(number)")
    }

    // MARK: Tuner — weight without typing

    private var tuner: some View {
        VStack(spacing: 12) {
            Divider().overlay(CH.separator)

            stepper(value: "\(LoadMath.trim(shownKg)) kg",
                    onValue: { onKeypad(shownKg) },
                    minus: { nudgeKg(-2.5) }, plus: { nudgeKg(2.5) },
                    minusLabel: "2.5 kilos lighter", plusLabel: "2.5 kilos heavier")

            HStack(spacing: 8) {
                Image(systemName: "circle.hexagongrid.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(CH.accent)
                Text(plateLine)
                    .font(.chassisNumberSmall)
                    .foregroundStyle(CH.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Plates: \(plateLine)")

            stepper(value: "\(shownReps) reps",
                    onValue: nil,
                    minus: { nudgeReps(-1) }, plus: { nudgeReps(1) },
                    minusLabel: "one rep fewer", plusLabel: "one rep more")
        }
        .padding(.bottom, 12)
    }

    private var plateLine: String {
        let s = LoadMath.plates(totalKg: shownKg)
        return s.isEmpty ? "under an empty bar" : s
    }

    private func stepper(value: String, onValue: (() -> Void)?,
                         minus: @escaping () -> Void, plus: @escaping () -> Void,
                         minusLabel: String, plusLabel: String) -> some View {
        HStack(spacing: 8) {
            stepButton("minus", action: minus).accessibilityLabel(minusLabel)
            Button { onValue?() } label: {
                Text(value)
                    .font(.chassisNumber)
                    .foregroundStyle(CH.textPrimary)
                    .contentTransition(.numericText())
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background {
                        RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CH.bgWell)
                    }
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(onValue == nil)
            .accessibilityHint(onValue == nil ? "" : "Opens the keypad")
            stepButton("plus", action: plus).accessibilityLabel(plusLabel)
        }
    }

    private func stepButton(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(CH.textSecondary)
                .frame(width: 56, height: 48)
                .background {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(CH.bgWell)
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(CH.stroke, lineWidth: 1)
                        }
                }
        }
        .buttonStyle(LoopPressStyle())
    }

    /// On a logged row the steppers write straight through to the record:
    /// editing is the same gesture as entering.
    private func nudgeKg(_ delta: Double) {
        let next = LoadMath.roundToPlate(max(barWeightKg, shownKg + delta))
        guard next != shownKg else { Feedback.edge(); return }
        Feedback.notch()
        if isLogged { onLog(next, shownReps) } else { draftKg = next }
    }

    private func nudgeReps(_ delta: Int) {
        let next = max(1, min(50, shownReps + delta))
        guard next != shownReps else { Feedback.edge(); return }
        Feedback.notch()
        if isLogged { onLog(shownKg, next) } else { draftReps = next }
    }

    // MARK: Feel — the rest timer's tenant

    private var feelStrip: some View {
        VStack(spacing: 8) {
            Divider().overlay(CH.separator)
            HStack(spacing: 4) {
                ForEach(Feel.allCases, id: \.self) { f in
                    let selected = shownFeel == f
                    Button {
                        Feedback.feel()
                        onFeel(f)
                    } label: {
                        Text(f.label)
                            .font(.chassisLabelCaps)
                            .tracking(0.7)
                            .textCase(.uppercase)
                            .fontWeight(selected ? .heavy : .bold)
                            .foregroundStyle(selected ? CH.onAccent : CH.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(selected ? CH.feel(f.severity) : CH.bgWell)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(selected ? Color.clear : CH.stroke, lineWidth: 1)
                            }
                    }
                    .buttonStyle(LoopPressStyle())
                    .accessibilityLabel("felt \(f.label)")
                    .accessibilityAddTraits(selected ? [.isSelected] : [])
                }
            }
        }
        .padding(.bottom, 12)
    }

    // MARK: Seeding

    /// A row is a pure function of its key, so it can be re-seeded at any time without
    /// inventing anything: logged values first, then the prescription, then the bar.
    private func seed() {
        if let set = logged, let kg = set.kg, let reps = set.reps {
            draftKg = kg
            draftReps = reps
            return
        }
        draftKg = targetKg ?? 0
        draftReps = targetReps
    }
}
