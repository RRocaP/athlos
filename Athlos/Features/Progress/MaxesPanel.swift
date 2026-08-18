//  MaxesPanel.swift — Chassis · Features/Progress
//  The five numbers everything else is worked out from.
//
//  A training max cannot be typed in. It is derived from an entered set — a weight and the
//  reps that were genuinely done with it — through Epley at 90%. That is why this panel
//  always shows the set behind the number: the training max is a conclusion, and the athlete
//  should be able to see the premise it came from.
//
//  A lift with nothing entered shows nothing. Not a zero, not a placeholder, not a greyed
//  "120 kg" that could be mistaken for a suggestion.

import SwiftUI

struct MaxesPanel: View {
    let log: TrainingLog

    private var entered: [Lift] {
        Lift.allCases.filter { log.maxes[$0]?.isUsable == true }
    }

    var body: some View {
        PathCard(title: "Training maxes", systemImage: "scalemass.fill") {
            if entered.isEmpty {
                PathNote(Copy.Empty.noMaxes)
            } else {
                VStack(spacing: 0) {
                    ForEach(entered) { lift in
                        row(lift)
                        if lift != entered.last {
                            Divider().overlay(CH.separator)
                        }
                    }
                }
                if entered.count < Lift.allCases.count {
                    PathNote(missingLine)
                }
                PathNote("Every prescribed weight is a percentage of these. "
                         + "Week 12 replaces them with what you actually test.")
            }
        }
    }

    private func row(_ lift: Lift) -> some View {
        let entry = log.maxes[lift]
        return HStack(alignment: .firstTextBaseline, spacing: Space.m) {
            VStack(alignment: .leading, spacing: Space.xxs) {
                Text(lift.label)
                    .font(.chassisBody)
                    .foregroundStyle(CH.textPrimary)
                if let entry {
                    Text("from \(LoadMath.trim(entry.weightKg)) × \(entry.reps)")
                        .font(.chassisCaption)
                        .foregroundStyle(CH.textTertiary)
                }
            }
            Spacer(minLength: Space.s)
            if let tm = entry?.trainingMaxKg {
                Text("\(LoadMath.trim(tm)) kg")
                    .font(.chassisNumber)
                    .foregroundStyle(CH.textPrimary)
            } else {
                Text("—")
                    .font(.chassisNumber)
                    .foregroundStyle(CH.textTertiary)
            }
        }
        .padding(.vertical, Space.m)
        .frame(minHeight: Metrics.hitTarget)
        .accessibilityElement(children: .combine)
    }

    private var missingLine: String {
        let missing = Lift.allCases.filter { log.maxes[$0]?.isUsable != true }
        let names = missing.map(\.label).joined(separator: ", ")
        return missing.count == 1
            ? "\(names) has no entered set, so its sessions show no target weight."
            : "\(names) have no entered set, so their sessions show no target weight."
    }
}
