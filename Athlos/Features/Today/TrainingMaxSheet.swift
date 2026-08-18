//  TrainingMaxSheet.swift — Chassis · Features/Today
//
//  The only place a load enters the app by hand, and the only gate in front of the loop.
//  He enters one honest set per lift; the training max is 90 % of the Epley estimate from it,
//  shown live as he steppers, so nothing is ever guessed on his behalf.
//
//  A lift with nothing entered stays empty and its targets render "— kg". Chassis does not
//  invent a starting weight.

import SwiftUI

struct TrainingMaxSheet: View {

    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var drafts: [Lift: TrainingMax] = [:]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(Copy.Empty.noMaxes)
                        .font(.chassisBody)
                        .lineSpacing(3)
                        .foregroundStyle(CH.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 4)

                    ForEach(Lift.allCases) { lift in
                        liftCard(lift)
                    }
                }
                .padding(16)
            }
            .background(CH.bgSheet)
            .navigationTitle("Training maxes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }.tint(CH.textSecondary)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save") { save() }
                        .tint(CH.accent)
                        .fontWeight(.semibold)
                        .disabled(!hasAnythingUsable)
                }
            }
            .onAppear { drafts = store.log.maxes }
        }
        .presentationDetents([.large])
        .presentationBackground(CH.bgSheet)
        .presentationCornerRadius(28)
        .presentationDragIndicator(.visible)
    }

    private var hasAnythingUsable: Bool { drafts.values.contains { $0.isUsable } }

    private func draft(_ lift: Lift) -> TrainingMax {
        drafts[lift] ?? TrainingMax(weightKg: 0, reps: 5)
    }

    private func liftCard(_ lift: Lift) -> some View {
        let d = draft(lift)
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(lift.label)
                    .font(.chassisHeadline)
                    .foregroundStyle(CH.textPrimary)
                Spacer(minLength: 8)
                Text(d.trainingMaxKg.map { "TM \(LoadMath.trim($0)) kg" } ?? "no training max")
                    .font(.chassisNumberSmall)
                    .foregroundStyle(d.trainingMaxKg == nil ? CH.textTertiary : CH.accent)
                    .contentTransition(.numericText())
            }

            stepper(value: "\(LoadMath.trim(d.weightKg)) kg",
                    minus: { bump(lift, kg: -2.5) },
                    plus: { bump(lift, kg: 2.5) },
                    minusLabel: "2.5 kilos lighter", plusLabel: "2.5 kilos heavier")

            stepper(value: "\(d.reps) reps",
                    minus: { bump(lift, reps: -1) },
                    plus: { bump(lift, reps: 1) },
                    minusLabel: "one rep fewer", plusLabel: "one rep more")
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

    private func stepper(value: String, minus: @escaping () -> Void, plus: @escaping () -> Void,
                         minusLabel: String, plusLabel: String) -> some View {
        HStack(spacing: 8) {
            stepButton("minus", action: minus).accessibilityLabel(minusLabel)
            Text(value)
                .font(.chassisNumber)
                .foregroundStyle(CH.textPrimary)
                .contentTransition(.numericText())
                .frame(maxWidth: .infinity, minHeight: 48)
                .background {
                    RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CH.bgWell)
                }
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

    private func bump(_ lift: Lift, kg: Double = 0, reps: Int = 0) {
        let d = draft(lift)
        let nextKg = kg == 0 ? d.weightKg : max(0, LoadMath.roundToPlate(d.weightKg + kg))
        let nextReps = reps == 0 ? d.reps : max(1, min(30, d.reps + reps))
        guard nextKg != d.weightKg || nextReps != d.reps else { Feedback.edge(); return }
        Feedback.notch()
        drafts[lift] = TrainingMax(weightKg: nextKg, reps: nextReps)
    }

    private func save() {
        for (lift, d) in drafts where d.isUsable {
            store.setMax(lift, weightKg: d.weightKg, reps: d.reps)
        }
        Feedback.sealed()
        dismiss()
    }
}
