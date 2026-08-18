//  ConditioningCard.swift — Chassis · Features/Workout
//
//  Energy-system work, rendered below the exercise list and visually apart from it. It is not
//  a set to be ticked before sealing: it does not appear in the progress rule, it does not
//  gate the seal button, and nothing it records reaches the load engine.
//
//  One tap logs the prescribed minutes and how it felt. The only typed number is whatever the
//  machine console reads at the end of the first interval block — same machine, same protocol,
//  four times across the cycle, which is the closest thing to a fitness test that needs no
//  partner, no mat and no gi.

import SwiftUI

struct ConditioningCard: View {

    let item: ConditioningItem
    let logged: LoggedSet?
    var onLog: (Feel) -> Void
    var onWork: (Double?) -> Void
    var onClear: () -> Void

    @State private var workText: String = ""
    @FocusState private var workFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(item.name)
                    .font(.chassisHeadline)
                    .foregroundStyle(CH.textPrimary)
                Spacer(minLength: 8)
                Text(item.whenLabel)
                    .font(.chassisLabel)
                    .tracking(0.4)
                    .foregroundStyle(CH.textTertiary)
            }

            Text(item.detail)
                .font(.chassisBody)
                .lineSpacing(3)
                .foregroundStyle(CH.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(item.anchor)
                .font(.chassisCaption)
                .lineSpacing(2)
                .foregroundStyle(CH.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            if let logged, let minutes = logged.minutes {
                doneRow(minutes: minutes, feel: logged.feel)
                workField
            } else {
                feelRow
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(CH.bgWell)
        }
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(CH.separator, lineWidth: 1)
        }
        .onAppear { workText = logged?.work.map { LoadMath.trim($0) } ?? "" }
    }

    // MARK: Logging

    /// Four taps, one per feel. Logging and grading the piece are the same gesture — there is
    /// no state in which minutes exist without a feel attached to them.
    private var feelRow: some View {
        HStack(spacing: 8) {
            ForEach(Feel.allCases, id: \.self) { feel in
                Button {
                    Feedback.logged()
                    onLog(feel)
                } label: {
                    Text(feel.label)
                        .font(.chassisLabelCaps)
                        .tracking(0.6)
                        .textCase(.uppercase)
                        .foregroundStyle(CH.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background {
                            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CH.bgCard)
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(CH.stroke, lineWidth: 1)
                        }
                }
                .buttonStyle(LoopPressStyle())
                .accessibilityLabel("Log \(item.name), \(Int(item.targetMinutes)) minutes, felt \(feel.label)")
            }
        }
    }

    private func doneRow(minutes: Double, feel: Feel?) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(CH.accent)
            Text("\(LoadMath.trim(minutes)) min" + (feel.map { " · \($0.label)" } ?? ""))
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textSecondary)
            Spacer(minLength: 0)
            Button {
                Feedback.undone()
                workText = ""
                onClear()
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(CH.textTertiary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Clear \(item.name)")
        }
    }

    private var workField: some View {
        HStack(spacing: 8) {
            Text("Console")
                .font(.chassisLabel)
                .tracking(0.4)
                .foregroundStyle(CH.textTertiary)
            TextField("kJ, cal or km", text: $workText)
                .font(.chassisNumberSmall)
                .foregroundStyle(CH.textPrimary)
                .keyboardType(.decimalPad)
                .focused($workFocused)
                .multilineTextAlignment(.trailing)
                .onChange(of: workFocused) { _, focused in
                    guard !focused else { return }
                    onWork(Double(workText.replacingOccurrences(of: ",", with: ".")))
                }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(CH.bgCard)
        }
    }
}
