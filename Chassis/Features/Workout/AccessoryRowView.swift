//  AccessoryRowView.swift — Chassis · Features/Workout
//
//  An accessory set is a tick, not a weight. The model makes that unrepresentable any other
//  way (`LoggedSet.ticked`), and it is also the honest UI: nobody wants to type a number for
//  the third set of carries. One strip of tick targets, each ≥ 44 pt, each one tap to set and
//  one tap to clear.

import SwiftUI

struct AccessoryRowView: View {

    let exercise: Exercise
    let done: [Bool]
    var onTick: (Int) -> Void
    var onClear: (Int) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(done.enumerated()), id: \.offset) { index, isDone in
                Button {
                    if isDone {
                        Feedback.undone()
                        onClear(index)
                    } else {
                        Feedback.logged()
                        onTick(index)
                    }
                } label: {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(isDone ? CH.accent : CH.bgWell)
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(isDone ? Color.clear : CH.stroke, lineWidth: 1)
                        if isDone {
                            Image(systemName: "checkmark")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(CH.onAccent)
                        } else {
                            Text("\(index + 1)")
                                .font(.chassisNumberSmall)
                                .foregroundStyle(CH.textTertiary)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(LoopPressStyle())
                .accessibilityLabel(isDone
                                    ? "Set \(index + 1) of \(exercise.name), done. Tap to clear."
                                    : "Mark set \(index + 1) of \(exercise.name) done")
                .accessibilityAddTraits(isDone ? [.isSelected] : [])
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(CH.bgCard)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(CH.separator, lineWidth: 1)
        }
    }
}
